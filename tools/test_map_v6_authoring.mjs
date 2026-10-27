// Authoring regressions, not a claim that the atlas has full geographic coverage.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import {spawnSync} from 'node:child_process';
import {inspectTopology,near} from './map_topology.mjs';

const root=path.resolve(import.meta.dirname,'..');
const live=['locations.json','map_routes.json'].map(n=>path.join(root,'game/content/definitions',n));
const hash=f=>crypto.createHash('sha256').update(fs.readFileSync(f)).digest('hex');
const before=live.map(hash);
const build=args=>spawnSync(process.execPath,[path.join(root,'tools/build_map_v6.mjs'),...args],{cwd:root,encoding:'utf8'});
const first=build([]);
assert.equal(first.status,0,first.stderr);
const candidate=path.join(root,'design/map_v6/candidate');
const staged=path.join(candidate,'map_routes.json');
const stagedHash=hash(staged);
assert.equal(build([]).status,0);
assert.equal(hash(staged),stagedHash,'Identical survey coordinates must compile identically');
const denied=build(['--publish']);
assert.notEqual(denied.status,0,'An unreviewed survey must not publish');
assert.match(denied.stderr,/Publication blocked/);
assert.deepEqual(live.map(hash),before,'Neither compilation nor rejected publication may overwrite the live atlas');

const routes=JSON.parse(fs.readFileSync(staged,'utf8'));
const locations=JSON.parse(fs.readFileSync(path.join(candidate,'locations.json'),'utf8'));
const original=JSON.parse(fs.readFileSync(live[0],'utf8').replace(/^\uFEFF/,''));
assert.deepEqual(locations.locations.map(l=>l.location_id).sort(),original.locations.map(l=>l.location_id).sort());
const topology=inspectTopology(routes,locations);
assert.deepEqual(topology.errors,[]);
assert.deepEqual(topology.unused_nodes,[]);
assert.deepEqual(topology.duplicate_edges,[]);
assert.deepEqual(topology.missing_junctions,[]);
assert.deepEqual(topology.unresolved_crossings,[],'Publication cannot retain ambiguous surface intersections');
const edges=[...routes.sectors.flatMap(g=>g.edges),...routes.portals];
for(const id of ['cn_ce','cem_swm','ces_swe','swm_swe','swe_sws','sws_sc','c_river_c_pe',
 'ir_it','ir_pl','iw_im','iw_ifw','im_ifm','ifw_ifm','ifm_ism','isw_ism',
 'ife_ise','it_isr','ism_ise','ise_isr','cel_ie','ie_ir','ie_ife'])
 assert(!edges.some(e=>(e.edge_id??e.portal_id)===id),`Discarded shortcut ${id} reintroduced`);
const world=new Map();
for(const g of routes.sectors){
 const b=locations.sectors.find(s=>s.sector_id===g.sector_id).global_bounds;
 for(const n of g.nodes)world.set(n.node_id,[(b[0]+n.x*b[2]/100)*100,(b[1]+n.y*b[3]/100)*100]);
}
const rail=edges.find(e=>(e.edge_id??e.portal_id)==='M2_2');
assert(rail,'Missing cross-sector M2 service');
for(const node of ['s_block_exit','s_bank_lower','s_deck_lower'])
 assert(rail.global_points.some(p=>near(p,world.get(node),1e-8)),`M2 retained the old approach instead of ${node}`);
const has=(a,b)=>edges.some(e=>(e.from??e.from_node)===a&&(e.to??e.to_node)===b||
 (e.from??e.from_node)===b&&(e.to??e.to_node)===a);
assert(has('c_avenue_cross','ce')&&has('c_avenue_cross','c_river_s'),'Avenue crossing must allow real turns');
assert(!has('c_north_c','c_north_e'),'The tower grid must not become a street');
assert(has('ir','i_bridge_fork')&&has('i_bridge_fork','it')&&has('i_bridge_fork','pl'),
 'Industrial bridge and coastal exit must use a single surveyed fork');
assert(has('ifm','i_main_lower')&&has('i_frontage_e','i_main_lower')&&
 has('i_main_lower','i_pump_turn')&&has('i_pump_turn','ism'),
 'Pumping approaches must share the surveyed main road, not intersecting shortcuts');
for(const [a,b] of [['i_w_upper','i_upper_inner'],['i_upper_inner','i_main_upper'],
 ['i_top_entry','i_upper_inner'],['i_upper_inner','i_mid_e'],['i_mid_w','isw'],['i_mid_e','i_frontage_e']])
 assert(has(a,b),`Missing industrial service corridor ${a} -> ${b}`);
assert(near(world.get('port_bay_cross'),[60+345/1254*10,60+354/1254*10],1e-8),
 'Bay junction must not drift back into the adjacent block');
const westRail=edges.find(e=>(e.edge_id??e.portal_id)==='M1_2');
for(const node of ['i_main_lower','i_pump_turn'])
 assert(westRail.global_points.some(p=>near(p,world.get(node),1e-8)),`M1 retained a discarded pumping approach instead of ${node}`);
for(const service of routes.metro_lines){
 const used=new Set();
 const key=p=>p.map(v=>v.toFixed(8)).join(',');
 for(let i=1;i<service.global_points.length;i++){
  const a=key(service.global_points[i-1]),b=key(service.global_points[i]);
  if(a===b)continue;
  const segment=[a,b].sort().join('|');
  assert(!used.has(segment),`${service.line_id} repeats the same physical segment instead of progressing`);
  used.add(segment);
 }
}
const baySection=edges.filter(e=>[(e.from??e.from_node),(e.to??e.to_node)].sort().join('|')==='p_curve_join|port_bay_cross'&&e.transport_kind!=='rail');
assert.equal(baySection.length,1,'Bay frontage must not have two overlapping bypasses');
const shoreSection=edges.filter(e=>[(e.from??e.from_node),(e.to??e.to_node)].sort().join('|')==='p_shore|pc'&&e.transport_kind!=='rail');
assert.equal(shoreSection.length,1,'Container access must share its physical shore junction');
assert(has('p_ring_w','p_curve_join')&&has('p_curve_join','spl')&&has('p_ring_e','p_dock_s'),
 'Inner port roads must turn at the shared warehouse frontage');
assert.deepEqual(routes.metro_lines.find(l=>l.line_id==='M1').global_stations.map(s=>s.station_id),
 ['station_cn','station_pw','station_cws','station_ism','station_ir'],'M1 must not reverse the industrial leg');
const eastRail=edges.find(e=>(e.edge_id??e.portal_id)==='M3_0');
assert(eastRail.global_points.some(p=>near(p,world.get('c_river_s'),1e-8)),'M3 must approach along the eastern river corridor');
assert(has('ife','i_factory_sw')&&has('i_factory_sw','ise')&&
 has('i_factory_sw','i_factory_se')&&has('it','i_factory_se')&&has('i_factory_se','isr'),
 'Factory perimeter must join both surveyed approaches without roof diagonals');
assert(has('ism','i_south_cross')&&has('ise','i_south_cross')&&has('i_south_cross','i_coast_join'),
 'Southern approaches must share the real turn, not overlapping bypasses');
assert(has('cel','i_ramp_join')&&has('ie','i_ramp_join')&&has('i_ramp_join','ir'),
 'North ramp must join the bridge avenue, not reverse into the interchange');
const intersectorRail=edges.find(e=>(e.edge_id??e.portal_id)==='M3_1');
assert(intersectorRail.global_points.some(p=>near(p,world.get('i_ramp_join'),1e-8)),'M3 must use the surveyed ramp junction');
assert(!intersectorRail.global_points.some(p=>near(p,world.get('ie'),1e-8)),
 'M3 must not turn west to ie and then repeat the same avenue eastward');
for(const e of edges.filter(e=>e.source_corridor_id==='ism_ise')) {
 const p=e.global_points;
 assert(p.slice(1).every((v,i)=>v[1]>=p[i][1]),'Southern avenue must not contain the mixed-camera northward jump');
}
// Interior lanes must be connected turns, not decorations or a bypass of the
// subdivided west avenue. Restrict narrow alleys until vehicle access is known.
const servicePairs=[['i_ne_upper','i_service_n'],['i_ne_middle','i_service_m'],
 ['i_ne_lower','i_service_l'],['i_ne_bottom','i_service_b'],
 ['i_service_n','i_service_m'],['i_service_m','i_service_l'],['i_service_l','i_service_b']];
for(const [a,b] of servicePairs){
 const matches=edges.filter(e=>e.from===a&&e.to===b);
 assert.equal(matches.length,1,`Interior lane ${a} -> ${b} must exist exactly once`);
 const e=matches[0];
 assert.equal(e.transport_kind,'access');
 assert.equal(e.corridor_kind,'service');
 assert.deepEqual(e.modes,['walk','underground','metro']);
 assert(!e.metro_line,'A foot approach must not masquerade as rail');
}
const neTurns=['ie','i_ne_upper','i_ne_middle','i_ne_lower','i_ne_bottom','ife'];
assert.equal(edges.filter(e=>e.source_corridor_id==='ie_ife').length,5);
for(let i=1;i<neTurns.length;i++)assert(has(neTurns[i-1],neTurns[i]),'Every service intersection must allow a turn');
assert(near(world.get('i_main_upper'),[16+285/1254*20,54+455/1254*20],1e-8),
 'The central junction must stay on the surveyed avenue, not inside the factory');
assert(near(world.get('i_service_b'),[24+700/1254*16,58+1020/1254*17],1e-8),
 'The lower lane must remain below the warehouse annexes');
// Independently exercise the service subgraph, including all three interior
// blocks. Cars must reach the west junctions, but not the narrow inner spine.
const reachable=(start,mode)=>{
 const seen=new Set([start]),queue=[start];
 while(queue.length){
  const at=queue.shift();
  for(const e of edges.filter(e=>e.modes.includes(mode))){
   const a=e.from??e.from_node,b=e.to??e.to_node;
   const next=a===at?b:b===at?a:null;
   if(next&&!seen.has(next)){seen.add(next);queue.push(next);}
  }
 }
 return seen;
};
for(const mode of ['walk','underground','metro'])
 for(const n of ['i_service_n','i_service_m','i_service_l','i_service_b'])
  assert(reachable('ifm',mode).has(n),`${mode} must be able to reach ${n}`);
for(const mode of ['taxi','vehicle']){
 const reached=reachable('ifm',mode);
 for(const n of neTurns)assert(reached.has(n),`${mode} lost avenue access to ${n}`);
 for(const n of ['i_service_n','i_service_m','i_service_l','i_service_b'])
  assert(!reached.has(n),`${mode} must not enter an unverified narrow alley`);
}
console.log(JSON.stringify({status:'PASS_AUTHORING_NOT_GEOGRAPHIC_APPROVAL',live_unchanged:true,
 deterministic:true,removed_shortcuts_preserved:true,metro_approach_corrected:true,interior_access_checked:true,
 pending_crossing_groups:topology.unresolved_crossings.length,network_sha256:stagedHash}));
