// Explicit publication of a reviewed exact revision, independent of the compiler.
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import {inspectTopology} from './map_topology.mjs';

const root=path.resolve(import.meta.dirname,'..');
const args=process.argv.slice(2);
const option=name=>args.find(a=>a.startsWith(name+'='))?.slice(name.length+1);
const candidate=path.join(root,'design/map_v6/candidate');
const live=path.join(root,'game/content/definitions');
const target=path.resolve(option('--target')||live);
const digest=bytes=>crypto.createHash('sha256').update(bytes).digest('hex');
const read=file=>JSON.parse(fs.readFileSync(file,'utf8').replace(/^\uFEFF/,''));
const approvalPath=option('--approval');
if(!approvalPath)throw Error('Publication blocked: an exact-hash review manifest is required.');
const approval=read(path.resolve(root,approvalPath));
if(approval.status!=='REVIEWED_FOR_RUNTIME_INTEGRATION')throw Error('Publication blocked: review status missing.');
const files=['locations.json','map_routes.json'];
const next=files.map(name=>fs.readFileSync(path.join(candidate,name)));
for(let i=0;i<files.length;i++)if(approval.files?.[files[i]]!==digest(next[i]))
 throw Error(`Publication blocked: stale review for ${files[i]}.`);
const locations=JSON.parse(next[0]),routes=JSON.parse(next[1]);
const topology=inspectTopology(routes,locations);
for(const key of ['errors','unused_nodes','duplicate_edges','missing_junctions','unresolved_crossings'])
 if(topology[key].length)throw Error(`Publication blocked: ${key}.`);
for(const resource of [locations.global_image,...locations.sectors.map(s=>s.image)]){
 const file=path.join(root,'game',resource.replace(/^res:\/\//,''));
 if(!fs.existsSync(file)||approval.assets?.[resource]!==digest(fs.readFileSync(file)))
  throw Error(`Publication blocked: unreviewed image ${resource}.`);
}
if(!approval.evidence?.length)throw Error('Publication blocked: visual evidence missing.');
for(const file of approval.evidence)if(!fs.existsSync(path.resolve(root,file)))throw Error(`Missing evidence ${file}`);
const injecting=args.includes('--inject-after-first');
if(injecting&&target===live)throw Error('Fault injection is allowed only on an isolated target.');
fs.mkdirSync(target,{recursive:true});
const previous=files.map(name=>fs.existsSync(path.join(target,name))?fs.readFileSync(path.join(target,name)):null);
const backup=path.join(target===live?path.join(root,'design/verification/map_v6_20261005_integration'):target,
 'publication_backup_'+Date.now());
fs.mkdirSync(backup,{recursive:true});
for(let i=0;i<files.length;i++)if(previous[i])fs.writeFileSync(path.join(backup,files[i]),previous[i]);
try{
 for(let i=0;i<files.length;i++){
  const destination=path.join(target,files[i]);
  const temporary=destination+'.v6-pending';
  fs.writeFileSync(temporary,next[i]);
  fs.renameSync(temporary,destination);
  if(injecting&&i===0)throw Error('Injected publication failure');
 }
}catch(error){
 for(let i=0;i<files.length;i++){
  const destination=path.join(target,files[i]);
  if(previous[i])fs.writeFileSync(destination,previous[i]);
  else if(fs.existsSync(destination))fs.unlinkSync(destination);
 }
 throw error;
}
console.log(JSON.stringify({status:'PUBLISHED',target,backup,network_sha256:digest(next[1]),
 nodes:routes.sectors.reduce((n,g)=>n+g.nodes.length,0),edges:routes.sectors.reduce((n,g)=>n+g.edges.length,0),
 portals:routes.portals.length,locations:locations.locations.length,metro:routes.metro_lines.length}));
