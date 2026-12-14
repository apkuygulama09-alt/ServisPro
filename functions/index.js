const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { onDocumentCreated, onDocumentWritten } = require("firebase-functions/v2/firestore");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const { initializeApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const { FieldValue, Timestamp, getFirestore } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");
const { getStorage } = require("firebase-admin/storage");
const crypto = require("crypto");

initializeApp();
const db = getFirestore();

const callableOptions = {
  region: "europe-west1",
  cors: true,
  // Web App Check anahtarı tanımlandıktan sonra Firebase Console'dan zorunlu kılınır.
  enforceAppCheck: false,
};

function requiredString(value, name, maxLength) {
  if (typeof value !== "string" || !value.trim() || value.trim().length > maxLength) {
    throw new HttpsError("invalid-argument", `${name} geçersiz.`);
  }
  return value.trim();
}

function ownerId(request) {
  if (!request.auth || request.auth.token.email_verified !== true) {
    throw new HttpsError("unauthenticated", "Doğrulanmış yönetici hesabı gerekli.");
  }
  return request.auth.uid;
}

exports.submitFeedback = onCall(callableOptions, async (request) => {
  const businessId = requiredString(request.data?.businessId, "İşletme", 128);
  const score = Number(request.data?.score);
  const comment = typeof request.data?.comment === "string" ? request.data.comment.trim() : "";
  const tableId = request.data?.tableId == null ? null : requiredString(request.data.tableId, "Masa", 128);
  const waiterId = request.data?.waiterId == null ? null : requiredString(request.data.waiterId, "Garson", 128);
  if (!Number.isInteger(score) || score < 1 || score > 5 || comment.length > 500 || (tableId && waiterId)) {
    throw new HttpsError("invalid-argument", "Değerlendirme verileri geçersiz.");
  }

  const publicRef = db.collection("publicBusinesses").doc(businessId);
  const publicDoc = await publicRef.get();
  if (!publicDoc.exists || publicDoc.data()?.features?.feedback === false) {
    throw new HttpsError("failed-precondition", "Değerlendirme özelliği kapalı.");
  }

  if (tableId || waiterId) {
    const type = tableId ? "tables" : "waiters";
    const targetId = tableId || waiterId;
    const feature = tableId ? "tableQr" : "waiterQr";
    if (publicDoc.data()?.features?.[feature] !== true) {
      throw new HttpsError("failed-precondition", "Bu QR türü kapalı.");
    }
    const target = await db.collection("businesses").doc(businessId).collection(type).doc(targetId).get();
    if (!target.exists || target.data()?.active === false) {
      throw new HttpsError("not-found", "QR hedefi bulunamadı veya pasif.");
    }
  }

  const ip = request.rawRequest?.ip || request.rawRequest?.headers?.["x-forwarded-for"] || "unknown";
  const agent = request.rawRequest?.headers?.["user-agent"] || "unknown";
  const fingerprint = crypto.createHash("sha256").update(`${businessId}|${ip}|${agent}`).digest("hex");
  const rateRef = db.collection("_feedbackRateLimits").doc(fingerprint);
  await db.runTransaction(async (transaction) => {
    const rateDoc = await transaction.get(rateRef);
    const now = Date.now();
    const previous = rateDoc.data()?.lastAt?.toMillis?.() || 0;
    if (now - previous < 30000) {
      throw new HttpsError("resource-exhausted", "Yeni değerlendirme için biraz bekleyin.");
    }
    transaction.set(rateRef, { lastAt: FieldValue.serverTimestamp(), expiresAt: new Date(now + 86400000) });
  });

  const feedback = await publicRef.collection("feedback").add({
    score,
    comment,
    tableId,
    waiterId,
    createdAt: FieldValue.serverTimestamp(),
    source: "callable-v1",
  });
  return { id: feedback.id };
});

exports.createBusinessEntity = onCall(callableOptions, async (request) => {
  const uid = ownerId(request);
  const type = request.data?.type;
  if (type !== "tables" && type !== "waiters") {
    throw new HttpsError("invalid-argument", "Kayıt türü geçersiz.");
  }
  const name = requiredString(request.data?.name, "Ad", 80);
  const collection = db.collection("businesses").doc(uid).collection(type);
  return db.runTransaction(async (transaction) => {
    const existing = await transaction.get(collection.limit(20));
    if (existing.size >= 20) throw new HttpsError("resource-exhausted", "En fazla 20 kayıt eklenebilir.");
    const ref = collection.doc();
    transaction.create(ref, { name, active: true, createdAt: FieldValue.serverTimestamp() });
    return { id: ref.id };
  });
});

exports.deleteAccount = onCall(callableOptions, async (request) => {
  const uid = ownerId(request);
  const privateRef = db.collection("businesses").doc(uid);
  const publicRef = db.collection("publicBusinesses").doc(uid);
  await db.recursiveDelete(privateRef);
  await db.recursiveDelete(publicRef);
  await db.collection("users").doc(uid).delete();
  await getStorage().bucket().deleteFiles({ prefix: `businesses/${uid}/` }).catch((error) => {
    if (error.code !== 404) throw error;
  });
  await getAuth().deleteUser(uid);
  return { deleted: true };
});

exports.cleanupMenuImage = onDocumentWritten(
  { document: "publicBusinesses/{businessId}/menuItems/{itemId}", region: "europe-west1" },
  async (event) => {
    const beforePath = event.data?.before?.data()?.imagePath;
    const afterPath = event.data?.after?.data()?.imagePath;
    if (!beforePath || beforePath === afterPath) return;
    if (!beforePath.startsWith(`businesses/${event.params.businessId}/menu/`)) return;
    await getStorage().bucket().file(beforePath).delete({ ignoreNotFound: true });
  },
);

exports.notifyLowScore = onDocumentCreated(
  { document: "publicBusinesses/{businessId}/feedback/{feedbackId}", region: "europe-west1" },
  async (event) => {
    const feedback = event.data?.data();
    if (!feedback || Number(feedback.score) > 2) return;
    const businessId = event.params.businessId;
    const business = await db.collection("businesses").doc(businessId).get();
    if (business.data()?.notificationPreferences?.lowScore === false) return;
    const devices = await db.collection("businesses").doc(businessId).collection("devices").get();
    const tokens = devices.docs.map((document) => document.data().token).filter(Boolean);
    if (tokens.length === 0) return;
    const source = feedback.tableId ? "Bir masa" : feedback.waiterId ? "Bir garson" : "İşletmeniz";
    const response = await getMessaging().sendEachForMulticast({
      tokens,
      notification: { title: "Düşük puan uyarısı", body: `${source} için ${feedback.score} yıldızlı yeni değerlendirme geldi.` },
      data: { type: "low_score", businessId, feedbackId: event.params.feedbackId },
      android: { priority: "high" },
    });
    await Promise.all(response.responses.flatMap((result, index) =>
      !result.success && ["messaging/registration-token-not-registered", "messaging/invalid-registration-token"].includes(result.error?.code)
        ? [devices.docs[index].ref.delete()] : []));
  },
);

exports.sendWeeklySummaries = onSchedule(
  { schedule: "every monday 09:00", timeZone: "Europe/Istanbul", region: "europe-west1" },
  async () => {
    const businesses = await db.collection("businesses")
      .where("notificationPreferences.weeklySummary", "==", true).get();
    const start = Timestamp.fromMillis(Date.now() - 7 * 24 * 60 * 60 * 1000);
    for (const business of businesses.docs) {
      const [feedback, devices] = await Promise.all([
        db.collection("publicBusinesses").doc(business.id).collection("feedback")
          .where("createdAt", ">=", start).get(),
        business.ref.collection("devices").get(),
      ]);
      const tokens = devices.docs.map((document) => document.data().token).filter(Boolean);
      if (tokens.length === 0) continue;
      const scores = feedback.docs.map((document) => Number(document.data().score)).filter(Number.isFinite);
      const average = scores.length ? scores.reduce((sum, score) => sum + score, 0) / scores.length : 0;
      await getMessaging().sendEachForMulticast({
        tokens,
        notification: {
          title: "Haftalık Servis Pro Kafe/Restoran özeti",
          body: scores.length
            ? `${scores.length} değerlendirme, ortalama ${average.toFixed(1)}/5.`
            : "Bu hafta henüz değerlendirme gelmedi.",
        },
        data: { type: "weekly_summary", businessId: business.id },
      });
    }
  },
);
