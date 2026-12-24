// Disposable loopback fixture for test/integration/live_demo.dart. Restart
// this process between phases using the same new test database name.
import { MongoClient } from 'mongodb';
import { app } from './server.mjs';

const dbName = process.argv[2];
if (!/^cc_test_[0-9]+$/.test(dbName)) throw new Error('Use cc_test_ plus a fresh number');
const mongo = new MongoClient(process.env.MONGODB_URI, { serverSelectionTimeoutMS: 5000 });
await mongo.connect();
const collection = mongo.db(dbName).collection('snapshots');
const server = app(collection, { DEMO_TOKEN: process.env.DEMO_TOKEN });
let closing = false;
function finish() {
  if (closing) return;
  closing = true;
  server.close(() => mongo.close());
}
// Exit after a successful write or read, including a retry after a 409.
// A dead client cannot leave the test server running indefinitely.
server.on('request', (req, res) => {
  if (req.url === '/api/demo') res.on('finish', () => {
    if (res.statusCode === 200) finish();
  });
});
setTimeout(finish, 90000).unref();
server.listen(Number(process.env.PORT || 8787), '127.0.0.1', () =>
  console.log('Rehearsal fixture ready'));
