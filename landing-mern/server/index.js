require('dotenv').config();
const path = require('path');
const fs = require('fs');
const express = require('express');
const cors = require('cors');
const mongoose = require('mongoose');

const app = express();
const PORT = Number(process.env.PORT) || 5000;
const MONGO_URI =
  process.env.MONGO_URI || 'mongodb://127.0.0.1:27017/invoice_maker_landing';
const APK_URL =
  process.env.APK_URL ||
  'https://github.com/Baakaa333/invoice-maker/releases/latest/download/invoice-maker.apk';

app.use(cors());
app.use(express.json());

// MongoDB model for tracking APK download stats.
const statsSchema = new mongoose.Schema(
  {
    key: { type: String, unique: true, required: true },
    downloads: { type: Number, default: 0 },
  },
  { timestamps: true }
);
const Stats = mongoose.model('Stats', statsSchema);

let mongoReady = false;
let memoryDownloads = 0;

async function connectMongo() {
  try {
    await mongoose.connect(MONGO_URI, { serverSelectionTimeoutMS: 2500 });
    mongoReady = true;
    console.log('MongoDB connected:', MONGO_URI);
  } catch (err) {
    // shortcut: falls back to in-memory counter if MongoDB is unavailable locally.
    mongoReady = false;
    console.warn('MongoDB unavailable; using in-memory download counter.');
  }
}

async function getDownloadCount() {
  if (!mongoReady) return memoryDownloads;
  const doc = await Stats.findOne({ key: 'android_apk' }).lean();
  return doc ? doc.downloads : 0;
}

async function incrementDownloadCount() {
  if (!mongoReady) {
    memoryDownloads += 1;
    return memoryDownloads;
  }
  const doc = await Stats.findOneAndUpdate(
    { key: 'android_apk' },
    { $inc: { downloads: 1 } },
    { new: true, upsert: true }
  ).lean();
  return doc.downloads;
}

app.get('/api/info', async (_req, res) => {
  try {
    const downloads = await getDownloadCount();
    res.json({
      name: 'Invoice Maker',
      version: '1.0',
      platform: 'Android 8.0+',
      fileName: 'invoice-maker.apk',
      downloadUrl: APK_URL,
      repoUrl: 'https://github.com/Baakaa333/invoice-maker',
      downloads,
      storage: mongoReady ? 'mongodb' : 'memory',
    });
  } catch (err) {
    res.status(500).json({ error: 'Failed to load app info' });
  }
});

app.post('/api/downloads', async (_req, res) => {
  try {
    const downloads = await incrementDownloadCount();
    res.json({ downloads, downloadUrl: APK_URL });
  } catch (err) {
    res.status(500).json({ error: 'Failed to record download' });
  }
});

// Serve production React build when present.
const clientDist = path.join(__dirname, '..', 'client', 'dist');
if (fs.existsSync(clientDist)) {
  app.use(express.static(clientDist));
  app.get('*', (_req, res) => {
    res.sendFile(path.join(clientDist, 'index.html'));
  });
}

connectMongo().finally(() => {
  app.listen(PORT, '127.0.0.1', () => {
    console.log(`Invoice Maker MERN server running at http://127.0.0.1:${PORT}`);
  });
});
