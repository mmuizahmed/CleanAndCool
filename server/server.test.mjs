import test from 'node:test';
import assert from 'node:assert/strict';
import {app} from './server.mjs';

test('loopback demo contract with an in-memory collection double', async t => {
  let doc = null;
  const collection = {
    findOne: async () => doc,
    updateOne: async (filter, update, opts) => {
      if (!doc && opts.upsert) {
        doc = update.$set;
        return {upsertedCount:1};
      }
      if (doc.version !== filter.version) {
        if (opts.upsert) throw Object.assign(new Error('duplicate key'),{code:11000});
        return {matchedCount:0};
      }
      doc = update.$set;
      return {matchedCount:1};
    }
  };
  const token = crypto.randomUUID();
  const server = app(collection, {DEMO_TOKEN:token});
  await new Promise(resolve => server.listen(0,'127.0.0.1',resolve));
  t.after(() => server.close());
  const base = 'http://127.0.0.1:' + server.address().port;
  const headers = {Authorization:'Bearer '+token, 'Content-Type':'application/json'};
  const get = () => fetch(base+'/api/demo',{headers}).then(r=>r.json());
  const put = obj => fetch(base+'/api/demo',{headers,method:'PUT',body:JSON.stringify(obj)});
  assert.equal((await fetch(base+'/health')).status,200);
  assert.equal((await fetch(base+'/api/demo')).status,401);
  assert.equal((await fetch(base+'/health',{headers:{Origin:'https://example.org'}})).status,403);
  assert.deepEqual(await get(),{version:0,state:null});
  assert.equal((await put({version:0,state:{}})).status,400);
  const state = {
    hot:false,userId:'muiz',
    reports:[{id:'r1',title:'Cafe',lat:24.943,lng:67.045,photo:'',note:'',ai:'',
      status:'claimed',lead:'muiz',members:['muiz'],after:'',createdAt:new Date().toISOString()}],
    bags:[{code:'CC-000184',reportId:'r1',owner:'muiz',status:'weighed',
      pet:2500,aluminium:500,cardboard:2000,rejected:1000,xp:99999}]
  };
  const created = await put({version:0,state});
  assert.equal(created.status,200);
  assert.equal((await created.json()).state.bags[0].xp,190);
  assert.equal((await put({version:0,state})).status,409);
  assert.equal((await put({version:1,state})).status,200);
  assert.equal((await put({version:1,state})).status,409);
  state.bags.push(state.bags[0]);
  assert.equal((await put({version:2,state})).status,400);
  assert.equal((await get()).version,2);
  const unavailable = await fetch(base+'/api/analyze',{headers,method:'POST',body:'{"photo":"/9j/2Q=="}'});
  assert.equal(unavailable.status,503);
  assert.equal((await unavailable.json()).suggestion,undefined);
});
