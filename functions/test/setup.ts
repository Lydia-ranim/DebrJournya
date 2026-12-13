// Emulator settings for the scenario tests (`npm test` starts the emulators
// with `firebase emulators:exec`, which sets the *_EMULATOR_HOST variables).
process.env.GCLOUD_PROJECT ??= 'demo-debrjournya';
process.env.FIREBASE_CONFIG ??= JSON.stringify({
  projectId: process.env.GCLOUD_PROJECT,
  storageBucket: `${process.env.GCLOUD_PROJECT}.appspot.com`,
});
if (!process.env.FIRESTORE_EMULATOR_HOST) {
  throw new Error('Run the scenario tests with `npm test` (Firestore emulator needed).');
}
