// =============================================================================
// index.mjs – Lambda-Funktion FaceRecognition
// Autor:  Johannes
// Datum:  2026-12-09
// Quellen:
//   - https://docs.aws.amazon.com/rekognition/latest/APIReference/API_RecognizeCelebrities.html
//   - https://docs.aws.amazon.com/lambda/latest/dg/with-s3-example.html
//   - https://docs.aws.amazon.com/AWSJavaScriptSDK/v3/latest/client/rekognition/
//
// Wird durch einen Upload im In-Bucket ausgelöst, ruft Rekognition auf,
// speichert das Ergebnis als JSON im Out-Bucket und loggt Name + MatchConfidence.
// Das AWS SDK v3 ist in der Node.js-Runtime enthalten (kein npm install nötig).
// Wichtig: Es wird NUR in den Out-Bucket geschrieben (sonst Endlosschleife!).
// Status: SKELETT – die einzelnen Schritte sind noch zu implementieren.
// =============================================================================

// TODO: Imports (RekognitionClient, RecognizeCelebritiesCommand, S3Client, PutObjectCommand)

export const handler = async (event) => {
  // TODO 1: Bucket und Key aus event.Records[0].s3 lesen (Key URL-decodieren!)
  // TODO 2: RecognizeCelebritiesCommand mit Image: { S3Object: { Bucket, Name } }
  // TODO 3: Pro erkannter Person Name + MatchConfidence per console.log ausgeben
  // TODO 4: Ganze Antwort als <bildname>.json in den Out-Bucket schreiben
  //         (Name des Out-Buckets kommt aus der Umgebungsvariable OUT_BUCKET)
  // TODO 5: Fehlerbehandlung (kein Gesicht, falsches Format, Bild zu gross)
  console.log("Event empfangen:", JSON.stringify(event));
};
