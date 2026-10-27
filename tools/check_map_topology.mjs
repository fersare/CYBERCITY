import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import {inspectTopology} from './map_topology.mjs';
const root=path.resolve(import.meta.dirname,'..');
const directory=path.resolve(root,process.argv[2]||'design/map_v6/candidate');
const read=name=>JSON.parse(fs.readFileSync(path.join(directory,name),'utf8').replace(/^\uFEFF/,''));
const report=inspectTopology(read('map_routes.json'),read('locations.json'));
report.network_sha256=crypto.createHash('sha256').update(fs.readFileSync(path.join(directory,'map_routes.json'))).digest('hex');
const output=path.join(directory,'topology_review.json');
fs.writeFileSync(output,JSON.stringify(report,null,2)+'\n');
console.log(JSON.stringify({status:report.status,errors:report.errors.length,unused_nodes:report.unused_nodes.length,
 duplicates:report.duplicate_edges.length,missing_junctions:report.missing_junctions.length,unresolved_crossings:report.unresolved_crossings.length,report:output}));
if(report.errors.length)process.exitCode=1;
