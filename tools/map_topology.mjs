// Geometry diagnostics only. A crossing is not permission to merge road levels.
export function near(a,b,tolerance){return Math.hypot(a[0]-b[0],a[1]-b[1])<=tolerance;}
export function pointOnSegment(p,a,b,tolerance){
 const dx=b[0]-a[0],dy=b[1]-a[1],length=dx*dx+dy*dy;
 if(length===0)return near(p,a,tolerance);
 const t=Math.max(0,Math.min(1,((p[0]-a[0])*dx+(p[1]-a[1])*dy)/length));
 return near(p,[a[0]+t*dx,a[1]+t*dy],tolerance);
}
export function intersection(a,b,c,d){
 const r=[b[0]-a[0],b[1]-a[1]],s=[d[0]-c[0],d[1]-c[1]];
 const cross=(u,v)=>u[0]*v[1]-u[1]*v[0];
 const denominator=cross(r,s);
 if(Math.abs(denominator)<1e-10)return null; // Collinear overlaps are a separate diagnostic.
 const delta=[c[0]-a[0],c[1]-a[1]],t=cross(delta,s)/denominator,u=cross(delta,r)/denominator;
 if(t < -1e-9 || t > 1+1e-9 || u < -1e-9 || u > 1+1e-9)return null;
 return [a[0]+t*r[0],a[1]+t*r[1]];
}
export function inspectTopology(routes,locations,{width=1254,tolerancePixels=.4}={}){
 const tolerance=tolerancePixels/width*100;
 const bounds=new Map(locations.sectors.map(s=>[s.sector_id,s.global_bounds]));
 const key=(s,n)=>s+'::'+n;
 const nodes=new Map();
 for(const g of routes.sectors){const b=bounds.get(g.sector_id);
  for(const n of g.nodes)nodes.set(key(g.sector_id,n.node_id),[(b[0]+n.x/100*b[2])*100,(b[1]+n.y/100*b[3])*100]);
 }
 const edges=[...routes.sectors.flatMap(g=>g.edges.map(e=>({...e,id:e.edge_id,a:key(g.sector_id,e.from),b:key(g.sector_id,e.to)}))),
  ...routes.portals.map(e=>({...e,id:e.portal_id,a:key(e.from_sector,e.from_node),b:key(e.to_sector,e.to_node)}))];
 const errors=[],missingJunctions=[],unresolvedCrossings=[],duplicateEdges=[];
 const degree=new Map([...nodes.keys()].map(n=>[n,0]));
 const byId=new Map();
 for(const e of edges){
  if(byId.has(e.id))errors.push({code:'DUPLICATE_ID',edge:e.id});byId.set(e.id,e);
  for(const n of [e.a,e.b]){if(!nodes.has(n))errors.push({code:'UNKNOWN_NODE',edge:e.id,node:n});else degree.set(n,degree.get(n)+1);}
  const p=e.global_points;
  if(!Array.isArray(p)||p.length<2){errors.push({code:'INVALID_POLYLINE',edge:e.id});continue;}
  if(p.some(v=>v.length!==2||v.some(x=>!Number.isFinite(x)||x<0||x>100)))errors.push({code:'OUTSIDE_ATLAS',edge:e.id});
  if(nodes.has(e.a)&&!near(p[0],nodes.get(e.a),tolerance))errors.push({code:'START_MISMATCH',edge:e.id});
  if(nodes.has(e.b)&&!near(p.at(-1),nodes.get(e.b),tolerance))errors.push({code:'END_MISMATCH',edge:e.id});
 }
 const roads=edges.filter(e=>e.transport_kind!=='rail'&&!e.id.startsWith('access_'));
 for(const e of roads){
  for(const [n,p] of nodes){
   if(n===e.a||n===e.b||n.split('::')[1].startsWith('metro_'))continue;
   if(near(p,e.global_points[0],tolerance)||near(p,e.global_points.at(-1),tolerance)){
    missingJunctions.push({code:'UNSHARED_ENDPOINT',edge:e.id,node:n,point:p});continue;
   }
   if(e.global_points.slice(1).some((b,i)=>pointOnSegment(p,e.global_points[i],b,tolerance)))
    missingJunctions.push({code:'NODE_PASSED_WITHOUT_TURN',edge:e.id,node:n,point:p});
  }
 }
 for(let i=0;i<roads.length;i++)for(let j=i+1;j<roads.length;j++){
  const a=roads[i],b=roads[j];
  if((a.a===b.a&&a.b===b.b)||(a.a===b.b&&a.b===b.a)){
   const q=a.a===b.a?b.global_points:[...b.global_points].reverse();
   if(a.global_points.length===q.length&&a.global_points.every((v,k)=>near(v,q[k],tolerance)))
    duplicateEdges.push({edges:[a.id,b.id],code:'DUPLICATE_GEOMETRY'});
  }
  const shared=[a.a,a.b].filter(n=>n===b.a||n===b.b).map(n=>nodes.get(n));
  const crossings=[];
  for(let k=1;k<a.global_points.length;k++)for(let l=1;l<b.global_points.length;l++){
   const p=intersection(a.global_points[k-1],a.global_points[k],b.global_points[l-1],b.global_points[l]);
   if(p&&!shared.some(q=>near(p,q,tolerance))&&!crossings.some(q=>near(p,q,tolerance)))crossings.push(p);
  }
  if(crossings.length)unresolvedCrossings.push({edges:[a.id,b.id],points:crossings,code:'REVIEW_TURN_OR_GRADE_REQUIRED'});
 }
 const unusedNodes=[...degree].filter(([,d])=>d===0).map(([n])=>n);
 for(const l of locations.locations){
  const n=key(l.sector_id,l.road_node),b=bounds.get(l.sector_id);
  if(!nodes.has(n)||degree.get(n)===0)errors.push({code:'UNREACHABLE_LOCATION',location:l.location_id,node:n});
  else if(!near(nodes.get(n),[(b[0]+l.x/100*b[2])*100,(b[1]+l.y/100*b[3])*100],tolerance))
   errors.push({code:'LOCATION_ANCHOR_MISMATCH',location:l.location_id});
 }
 return {status:'NOT_GEOGRAPHICALLY_APPROVED',tolerance_pixels:tolerancePixels,errors,unused_nodes:unusedNodes,
  duplicate_edges:duplicateEdges,missing_junctions:missingJunctions,unresolved_crossings:unresolvedCrossings,
  limitations:['No semantic road/water/footprint mask.','Crossings require manual turn, elevation and mode review.',
   'Passing topology does not certify street coverage or correspondence with sector images.']};
}
