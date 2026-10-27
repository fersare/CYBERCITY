// Authoring coordinates are percentages of the north-up v6 master, never icon centers.
// This compiler stages manual candidate corridors. Compilation is not approval.
import fs from 'node:fs';
import path from 'node:path';
const root = path.resolve(import.meta.dirname, '..');
const definitions = path.join(root, 'game/content/definitions');
const output = path.join(root,'design/map_v6/candidate');
const bounds = {sector_corporate:[0,0,50,50], sector_street:[50,0,50,50], sector_industrial:[0,50,50,50], sector_port:[50,50,50,50]};
const points = {
 cn:[23.3,8.5], cw:[8.2,19.6], pw:[20.6,19.6], pe:[24.8,19.6], ce:[39.7,19.7],
 cwm:[7.7,28.6], cm:[23.6,28.6], cem:[39.5,28.1],
 cws:[7.8,35.2], cms:[23.7,35.6], ces:[37.5,39.8], cse:[44.2,44.7],
 cwl:[8.1,49.8], cml:[23.4,54.1], cel:[32,54.9],
 sw:[55,16.8], sn:[65.5,12.8], sm:[65,29.2], swm:[54.1,28.5],
 swe:[53.8,38.2], sc:[65.5,43.3], se:[76.9,43.5], sea:[85.3,47.5],
 sws:[55.8,48.1], ss:[60.4,59.4], spl:[69.5,61.8],
 iw:[7.8,53.1], im:[23.4,55.1], ie:[32,59.7], ir:[41.4,60.4],
 ifw:[4.4,64.3], ifm:[18.1,68.1], ife:[31.1,71.9], it:[46.7,69.5],
 isw:[7.4,74.4], ism:[19.3,81.3], ise:[32.8,85.6], isr:[45.4,88.8],
 pl:[56.2,60.5], pt:[56.4,69.9], pc:[62.6,70.5], pr:[69.8,76.6],
 pu:[78.2,67.2], pf:[68,84.4], pb:[73.2,90.5],
};
// Ongoing survey: pixel coordinates read from the exact master camera, not
// generated sector thumbnails. Port locations sit on land-side frontage roads.
const C=(x,y)=>[x/25.08,y/25.08];
const S=(x,y)=>[50+x/25.08,y/25.08];
const I=(x,y)=>[x/25.08,50+y/25.08];
const P=(x,y)=>[50+x/25.08,50+y/25.08];
const industrialDetail=(x,y)=>[24+x/1254*16,58+y/1254*17];
const portDetail=(x,y)=>[62+x/1254*20,58+y/1254*16];
const streetDetail=(x,y)=>[52+x/1254*25,5+y/1254*30];
// Exact north-up QA camera (.30,.24,.26,.26); these are surveyed pixels,
// not an affine fit of a differently drawn sector image.
const riverDetail=(x,y)=>[30+x/1254*26,24+y/1254*26];
const borderDetail=(x,y)=>[28+x/1254*15,37+y/1254*23];
const streetBlocks=(x,y)=>[53+x/1254*10.5,29+y/1254*12.5];
const streetWest=(x,y)=>[50+x/1254*21,12+y/1254*34];
const streetBorder=(x,y)=>[50+x/1254*12,36+y/1254*20];
const industrialWest=(x,y)=>[x/1254*27,50+y/1254*32];
const industrialSouth=(x,y)=>[x/25.08,72+y/1254*28];
const industrialFactory=(x,y)=>[25+x/1254*25,65+y/1254*25];
const industrialLower=(x,y)=>[25+x/1254*25,80+y/1254*20];
const industrialNorth=(x,y)=>[28+x/1254*18,50+y/1254*12];
const industrialServiceNorth=(x,y)=>[16+x/1254*20,54+y/1254*20];
const portBay=(x,y)=>[60+x/1254*10,60+y/1254*10];
const portInner=(x,y)=>[58+x/1254*22,62+y/1254*22];
Object.assign(points,{cn:C(580,155),sn:S(440,345),
 iw:I(195,39),ifw:I(105,394),ifm:I(451,471),ife:I(691,519),
 isw:I(188,588),ism:I(461,824),ise:I(844,934),
 spl:P(481,385),pu:P(774,224),pc:P(265,622),pr:P(375,748),pf:P(456,845),pb:P(579,1013)});
points.ife=industrialDetail(232,926);
points.spl=portDetail(459,607);
points.port_bay_cross=portBay(345,354);
Object.assign(points,{
 i_bridge_fork:I(1155,262),
 i_w_upper:industrialWest(244,304),i_upper_inner:industrialWest(843,432),
 i_main_upper:industrialServiceNorth(285,455),i_top_entry:industrialWest(905,174),
 i_mid_w:industrialWest(394,655),i_mid_e:industrialWest(698,711),
 i_main_lower:industrialWest(765,875),isw:industrialWest(345,883),
 i_frontage_e:industrialWest(650,898),
 i_pump_turn:industrialSouth(301,389),
 i_factory_sw:industrialFactory(216,663),i_factory_se:industrialFactory(916,845),
 i_south_cross:industrialLower(352,591),i_coast_join:industrialLower(693,800),
 i_ramp_join:industrialNorth(610,1095),
 // Service grid west of the long eastern warehouse. Exact industrial_mid
 // camera pixels; its roof and the blank loading yard are not through-roads.
 i_ne_upper:industrialDetail(511,296),i_ne_middle:industrialDetail(422,482),
 i_ne_lower:industrialDetail(340,655),i_ne_bottom:industrialDetail(241,887),
 i_service_n:industrialDetail(887,407),i_service_m:industrialDetail(831,602),
 i_service_l:industrialDetail(774,786),i_service_b:industrialDetail(700,1020),
 p_shore:portInner(12,596),p_ring_w:portInner(333,265),p_ring_e:portInner(785,192),
 p_curve_join:portInner(570,220),
 p_artery_mid:portInner(571,490),p_artery_e:portInner(660,561),
 p_artery_end:portInner(1210,950),p_dock_s:portInner(736,515),
});
Object.assign(points,{
 c_nw:C(138,310),c_upper:C(275,204),c_boulevard:C(417,166),
 c_lane_nw:C(256,319),c_lane_ne:C(390,319),c_lane_c:C(580,319),
 c_lane_w:C(241,491),c_lane_e:C(390,491),
 c_lower_w:C(280,728),c_lower_turn:C(313,728),c_lower_e:C(346,728),
 c_south_w:C(280,885),c_south_e:C(350,885),
 c_bottom_w:C(270,1021),c_bottom_e:C(359,1021),c_bottom_inner:C(400,1021),
 c_far_w:C(270,1154),c_far_e:C(400,1154),c_far_main:C(592,1154),
 c_river_n:C(813,274),c_river_c:C(815,443),c_river_s:C(813,688),
});
Object.assign(points,{cwm:C(190,728),cm:C(592,728),ce:C(997,603),cem:C(997,688),c_bank_n:C(1004,387),
 c_top_c:C(704,141),c_top_e:C(813,141),
 c_north_w:C(580,207),c_north_c:C(704,207),c_north_e:C(813,207),
 c_park_w:C(580,259),c_park_c:C(704,259),
 c_grid_ne:C(925,274),c_grid_e:C(925,375),c_grid_se:C(925,446),
 c_east_ground:riverDetail(474,410),c_bridge_mid_w:riverDetail(482,450),
 c_east_curve:riverDetail(412,590),ces:riverDetail(312,784),cse:riverDetail(686,1044),
 c_east_local_n:C(895,688),c_east_local_s:riverDetail(274,410),
 c_south_main:C(592,960),c_main_bottom:C(592,1021),
 c_avenue_cross:C(813,499),
 c_ramp_lower:riverDetail(278,842),cel:borderDetail(422,976),
 s_block_nw:streetBlocks(174,18),s_block_n:streetBlocks(350,35),s_block_ne:streetBlocks(813,54),
 s_block_w1:streetBlocks(174,209),s_block_c1:streetBlocks(352,212),s_block_e1:streetBlocks(820,218),
 s_block_w2:streetBlocks(176,397),s_block_c2:streetBlocks(347,397),s_block_e2:streetBlocks(842,349),
 s_block_w3:streetBlocks(115,779),s_block_c3:streetBlocks(506,765),s_block_e3:streetBlocks(863,621),
 s_block_east:streetBlocks(991,558),s_block_c4:streetBlocks(506,917),s_block_e4:streetBlocks(863,917),
 s_block_c5:streetBlocks(485,1033),s_block_e5:streetBlocks(863,1033),
 s_block_exit:streetBlocks(0,1037),s_block_south:streetBlocks(476,1140),
 s_bank_lower:streetBorder(166,628),s_deck_lower:riverDetail(1135,1148),
 swm:riverDetail(1164,249),swe:riverDetail(1133,694),sws:riverDetail(1254,1192),
});
const discard=new Set(['cm_cem','pw_cm','ife_it','pr_pm','pu_pm','pt_pf','sc_spl','cem_swm','ces_swe','cn_ce','c_river_c_pe','swm_swe']);
const traces={
 cn_pw:[C(580,310),C(579,400),C(543,429)],
 cw_pw:[C(241,491),C(390,491)],
 cwm_cm:[C(280,728),C(346,728)],
 cws_cms:[C(280,885),C(350,885)],
 cn_ce:[C(744,153),C(850,154),C(936,210),C(995,258),C(1028,290),C(1042,324),C(1037,350),C(1018,384),C(1004,387),C(997,415),C(997,480),C(997,550)],
 pe_ce:[C(702,495),C(738,496),C(777,498),C(813,499),C(852,507),C(888,528),C(926,556),C(962,579)],
 ce_cem:[C(997,640),C(997,667)],
 ce_sw:[C(997,550),C(997,480),C(997,415),C(1004,387),C(1030,368),C(1074,367),C(1155,376),C(1250,404),[52.6,16.8]],
 cms_ces:[C(592,935),C(592,960),C(610,976),C(670,984),C(752,985),C(815,986),C(865,995)],
 cem_ces:[riverDetail(470,240),riverDetail(470,325),riverDetail(474,410),riverDetail(482,450),
  riverDetail(466,486),riverDetail(443,528),riverDetail(412,590),riverDetail(386,635),
  riverDetail(359,680),riverDetail(333,725),riverDetail(318,764)],
 ces_cse:[riverDetail(292,818),riverDetail(278,842),riverDetail(322,893),riverDetail(395,944),
  riverDetail(482,985),riverDetail(590,1016)],
 ces_cel:[riverDetail(292,818),riverDetail(278,842),riverDetail(263,871),riverDetail(247,901),
  borderDetail(485,451),borderDetail(463,518),borderDetail(450,592),borderDetail(449,675),
  borderDetail(443,760),borderDetail(432,855),borderDetail(422,928)],
 ce_swm:[riverDetail(500,19),riverDetail(544,66),riverDetail(607,106),riverDetail(667,140),
  riverDetail(733,166),riverDetail(806,193),riverDetail(900,214),riverDetail(1010,234)],
 c_bridge_mid_w_swe:[riverDetail(511,461),riverDetail(575,503),riverDetail(666,536),
  riverDetail(759,575),riverDetail(853,608),riverDetail(964,653),riverDetail(1054,686)],
 cse_sws:[riverDetail(850,1075),riverDetail(1000,1107),riverDetail(1135,1148),riverDetail(1216,1177)],
 swe_sws:[streetBlocks(0,1037),streetBorder(287,252),streetBorder(262,309),streetBorder(241,369),
  streetBorder(220,432),streetBorder(207,488),streetBorder(181,541),streetBorder(153,573),
  streetBorder(145,595),streetBorder(150,612),streetBorder(166,628),
  streetBorder(180,659),streetBorder(188,687),streetBorder(211,707),streetBorder(272,720),
  riverDetail(1135,1148),riverDetail(1216,1177)],
 sw_sn:[streetDetail(150,445),streetDetail(149,390),streetDetail(152,335),streetDetail(152,281),
  streetDetail(170,229),streetDetail(195,181),streetDetail(227,141),streetDetail(270,107),
  streetDetail(313,89),streetDetail(340,112),streetDetail(420,141),streetDetail(510,179),streetDetail(606,226),streetDetail(695,297)],
 sn_sm:[streetDetail(822,396),streetDetail(865,422),streetDetail(919,448),streetDetail(975,469),streetDetail(1024,480),
  streetDetail(1046,490),streetDetail(1041,512),streetDetail(1025,547),streetDetail(998,590),
  streetDetail(947,658),streetDetail(889,731),streetDetail(826,807),streetDetail(766,874),
  streetDetail(707,941),streetDetail(660,1001)],
 sw_swm:[S(143,492),S(137,559),S(112,629)],
 swm_sm:[streetBlocks(174,18),streetBlocks(350,35),streetBlocks(813,54),streetWest(814,652)],
 sm_sc:[S(376,794),S(387,859),S(390,940),S(391,1007)],
 sm_se:[S(433,769),S(477,787),S(523,812),S(570,842),S(612,883),S(627,943),S(651,1006)],
 swe_sc:[streetBlocks(0,1037),streetBlocks(174,1090),streetBlocks(318,1116),streetBlocks(476,1140),
  streetWest(620,1111),streetWest(740,1138),streetWest(820,1149)],
 sws_sc:[S(187,1220),S(230,1227),S(285,1198),S(324,1163),S(362,1123)],
 cwl_iw:[[8.0,51.1]],
 iw_im:[I(321,62),I(442,86),industrialWest(905,174),I(519,110)],
 iw_ifw:[industrialWest(331,158),industrialWest(290,253),industrialWest(244,304),industrialWest(215,409),industrialWest(199,510)],
 im_ifm:[industrialServiceNorth(450,108),industrialServiceNorth(425,151),industrialServiceNorth(400,205),
  industrialServiceNorth(375,261),industrialServiceNorth(350,315),industrialServiceNorth(320,374),
  industrialServiceNorth(285,455),industrialServiceNorth(255,530),industrialServiceNorth(225,605),
  industrialServiceNorth(195,680),industrialServiceNorth(165,755),industrialServiceNorth(135,830),
  industrialServiceNorth(110,890),industrialServiceNorth(118,915)],
 ifw_ifm:[industrialWest(394,655),I(341,447),industrialWest(698,711)],
 ifm_ife:[I(550,491),I(622,507)],
 ie_ife:[industrialDetail(600,146),industrialDetail(570,191),industrialDetail(541,247),industrialDetail(511,296),industrialDetail(487,350),industrialDetail(461,403),industrialDetail(432,459),industrialDetail(422,482),industrialDetail(406,514),industrialDetail(380,569),industrialDetail(355,624),industrialDetail(340,655),industrialDetail(329,679),industrialDetail(304,734),industrialDetail(278,789),industrialDetail(252,844),industrialDetail(241,887),industrialDetail(232,900)],
 cel_ie:[industrialNorth(360,553),industrialNorth(369,676),industrialNorth(402,805),industrialNorth(450,933),
  industrialNorth(512,1020),industrialNorth(558,1060),industrialNorth(610,1095),
  industrialNorth(490,1086),industrialNorth(410,1054)],
 ie_ir:[industrialNorth(410,1054),industrialNorth(490,1086),industrialNorth(610,1095),industrialNorth(760,1088)],
 ir_it:[I(1155,262),I(1180,310),I(1194,381),I(1196,420),I(1182,461)],
 ir_pl:[I(1155,262),I(1201,258),I(1254,247),P(31,242),P(94,251)],
 ifw_isw:[industrialWest(170,705),industrialWest(151,804),industrialWest(148,843),industrialWest(236,865)],
 ifm_ism:[industrialWest(800,800),industrialWest(765,875),industrialWest(718,985),
  industrialSouth(366,200),industrialSouth(346,268),industrialSouth(325,331),industrialSouth(301,389),
  industrialSouth(350,424)],
 isw_ism:[industrialWest(450,895),industrialWest(560,902),industrialWest(650,898),industrialWest(707,885),
  industrialWest(742,873),industrialWest(765,875),industrialWest(718,985),
  industrialSouth(366,200),industrialSouth(346,268),industrialSouth(325,331),industrialSouth(301,389),industrialSouth(350,424)],
 ism_ise:[industrialLower(-220,223),industrialLower(-100,277),industrialLower(0,321),
  industrialLower(110,405),industrialLower(235,505),industrialLower(352,591),
  industrialLower(371,544),industrialLower(396,495)],
 ife_ise:[industrialFactory(83,340),industrialFactory(88,440),industrialFactory(110,520),
  industrialFactory(144,566),industrialFactory(190,605),industrialFactory(216,663),
  industrialFactory(240,730),industrialFactory(278,820),industrialFactory(330,925),industrialFactory(381,1025)],
 it_isr:[industrialFactory(1050,290),industrialFactory(1025,370),industrialFactory(980,505),
  industrialFactory(940,650),industrialFactory(930,735),industrialFactory(920,800),industrialFactory(916,845),industrialFactory(924,904),
  industrialLower(915,220),industrialLower(949,300),industrialLower(980,360),
  industrialLower(1025,420),industrialLower(1060,485),industrialLower(1067,520)],
 ise_isr:[industrialLower(396,495),industrialLower(371,544),industrialLower(352,591),
  industrialLower(435,649),industrialLower(530,716),industrialLower(610,777),industrialLower(650,800),industrialLower(693,800),industrialLower(735,767),
  industrialLower(790,725),industrialLower(850,690),industrialLower(920,649),industrialLower(985,618),industrialLower(1030,585)],
 ss_spl:[P(300,250),P(330,266),P(337,278),P(334,291),portBay(370,310),portBay(345,354),
  portBay(500,443),portBay(675,538),portBay(840,625),portInner(570,220)],
 spl_pl:[portInner(570,220),portBay(840,625),portBay(675,538),portBay(500,443),
  portBay(345,354),P(270,320),P(236,307),P(197,285)],
 pc_pu:[P(239,614),P(215,581),portInner(12,596),P(188,520),P(213,461),P(251,414),P(290,372),portBay(250,500),portBay(315,410),portBay(345,354),
  portBay(500,443),portBay(675,538),portBay(840,625),portInner(570,220),
  portDetail(459,607),portInner(715,202),portInner(785,192),portDetail(665,485),portDetail(724,405),portDetail(767,345),portDetail(807,284),portDetail(852,225),portDetail(899,162),portDetail(945,98),portDetail(976,60),P(701,193),P(730,207)],
 pt_pc:[P(191,548),portInner(12,596),P(215,581),P(239,614)],
 pc_pr:[P(287,667),P(319,705),P(347,739)],
 pr_pf:[P(397,792),P(431,829)],
 pt_pf:[P(191,548),P(215,581),P(239,614),P(265,622),P(287,667),P(319,705),P(347,739),P(375,748),P(397,792),P(431,829)],
 pf_pb:[P(488,889),P(522,932),P(557,978)],
};
const sectorFor = p => p[0]<50 ? (p[1]<50?'sector_corporate':'sector_industrial') : (p[1]<50?'sector_street':'sector_port');
const local = (p,s) => [(p[0]-bounds[s][0])*2,(p[1]-bounds[s][1])*2];
const graphs = Object.keys(bounds).map(sector_id=>({sector_id,nodes:[],edges:[]}));
const graph = s=>graphs.find(g=>g.sector_id===s);
for(const [node_id,p] of Object.entries(points)){const s=sectorFor(p); const [x,y]=local(p,s);graph(s).nodes.push({node_id,x,y});}
const portals=[], roads={};
const surface=['walk','taxi','vehicle','underground','metro'];
function add(a,b,via=[],kind='avenue',id=`${a}_${b}`,modes=surface,line=''){
 if(!line && discard.has(id))return id;
 if(!line && traces[id])via=traces[id];
 const global_points=[points[a],...via,points[b]];
 const distance=Math.max(.01,global_points.slice(1).reduce((v,p,i)=>v+Math.hypot(p[0]-global_points[i][0],p[1]-global_points[i][1])*2,0));
 const from_sector=sectorFor(points[a]),to_sector=sectorFor(points[b]);
 const risk=kind==='local'?.5:kind==='service'?1.2:1;
 const exposure=kind==='local'?.6:kind==='service'?.15:1.5;
 const data={distance:Number(distance.toFixed(4)),modes,global_points,risk,exposure,transport_kind:line?'rail':'access',corridor_kind:kind};
 if(line)data.metro_line=line;
 if(from_sector===to_sector){graph(from_sector).edges.push({...data,edge_id:id,from:a,to:b,points:global_points.map(p=>local(p,from_sector))});}
 else{portals.push({...data,portal_id:id,from_sector,to_sector,from_node:a,to_node:b});}
 roads[id]={a,b,global_points,from_sector,to_sector};
 return id;
}
// Corporate: radial plaza is skirted, not crossed through its central structure.
add('cn','pw',[[23.1,12.7],[23.1,16.3],[21.5,17.7]],'local');
add('cn','ce',[[28,8.1],[34.3,8.2],[39.9,10.9],[41.1,14.1]],'avenue');
add('cw','pw',[[13.1,19.7],[18.7,19.7]]);
add('pw','pe',[[21.1,20.8],[22.7,21.6],[24.1,20.8]],'local');
add('pe','ce',[[29.5,19.7],[35.1,19.8]]);
add('cw','cwm',[[7.8,24.2]]); add('cwm','cws'); add('cws','cwl',[[8.1,42.8]]);
add('pw','cm',[[21.3,22.7],[23.8,24.9]],'local'); add('cm','cms',[],'local');
add('ce','cem',[[39.8,24.4]]); add('cem','ces',[[39.2,32],[37.5,36.1]]);
add('cwm','cm',[[15.4,28.6]],'local'); add('cm','cem',[[28.2,28.6],[30.4,26.5],[32,25.3],[36.6,25.1]],'local');
add('cws','cms',[[15.2,35.4],[19.9,35.7]],'local');
add('cms','ces',[[27.2,37.9],[32.6,39.9]],'local');
add('cms','cml',[[23.7,43.7],[23.5,49.2]],'local');
add('ces','cse',[[39.6,41.6],[41.4,43.4]]);
add('ces','cel',[[36.1,42.5],[34.2,47.2],[32.2,51.1]],'local');
// Candidate river crossings still require deck-by-deck visual acceptance.
add('ce','sw',[[42.8,15.1],[44.9,15.1],[48.1,15.7],[51.6,16.5]],'bridge');
add('cem','swm',[[42,27.5],[45.5,27.3],[49.2,28.2]],'bridge');
add('ces','swe',[[43.3,35.5],[46.8,36.6],[50,37.8]],'bridge');
add('cse','sws',[[47.5,45.2],[51.2,46.4],[54,47.5]],'bridge');
// Street: primary spine plus lower-exposure parallel neighborhood streets.
add('sw','sn',[[56.3,12.3],[58.2,7.3],[61.7,8.9],[65.3,10.2]]);
add('sw','swm',[[55.1,21.9]]); add('swm','swe',[[54.4,33.9]]); add('swe','sws',[[53.9,43.4]]);
add('sn','sm',[[66,16.7],[65.7,22.4]]);
add('swm','sm',[[59.4,29.1]],'local'); add('sm','sc',[[65.9,34.5],[65.8,38.9]]);
add('swe','sc',[[60.2,39.9],[63.6,42.7]],'local');
add('sm','se',[[69.5,31],[73.5,34.2],[75.2,39.6]],'local');
add('sc','se',[[70.6,43.6]],'local'); add('se','sea',[[81.4,44.2],[83.6,45.9]],'service');
add('sws','sc',[[59.3,49.1],[61,47.4],[63.6,44.8]],'local');
add('sws','ss',[[59.3,49.7],[61.3,51.7],[61.4,53.7],[60.3,56.6]]);
add('sc','spl',[[65.4,48.2],[66.2,51.9],[68,56.6]],'local');
add('ss','spl',[[64.7,60.4]],'local');
// Industrial: frontage roads, freight corridor and secondary factory accesses.
add('cwl','iw'); add('cml','im'); add('cel','ie',[[30.8,57.2]]);
add('iw','im',[[12.1,53.9],[18,54.9]]); add('im','ie',[[28.1,57.2]]);
add('ie','ir',[[36.7,60.5]]);
add('iw','ifw',[[6.7,57.5],[5.4,60.7]],'local');
add('im','ifm',[[21.6,59.7],[19.9,63.6]],'local');
add('ie','ife',[[29.8,64.6],[29.2,67.4]],'local');
add('ir','it',[[43.5,64.9]]);
add('ifw','ifm',[[10,65.7]],'local'); add('ifm','ife',[[25,70.1]],'local');
add('ife','it',[[37.6,68.7],[40,67.9],[43.3,69.1]],'local');
add('ifw','isw',[[6.5,71.6]],'service'); add('ifm','ism',[[14.4,75.3],[17.7,79.8]],'local');
add('ife','ise',[[29.8,76.5],[28.9,80.9]],'local');
add('it','isr',[[45.3,76.3],[43.1,80.8],[44.5,86.2]]);
add('isw','ism',[[12.1,77.2],[16.2,80.4]],'service');
add('ism','ise',[[25.5,83.3]],'service');
add('ise','isr',[[38.1,87.3]],'service');
// Port: bridge terminals, service quay and seawall road (never water shortcuts).
add('ir','pl',[[45.2,60.5],[49.4,60.1],[52.4,59.6]],'bridge');
add('it','pt',[[49.8,69.5],[53.6,69.8]],'bridge');
add('ss','pl',[[58.1,59.5]],'local'); add('spl','pl',[[65.4,63.1],[61.7,64.8],[59,65.5],[56.6,63.6]],'local');
add('pl','pt',[[54.5,63.1],[54.6,65.9],[55.4,68.1]]);
add('pt','pc'); add('pc','pu',[[66.1,66.8],[69.7,61.5],[72.5,63.4],[75.3,65.2]],'local');
add('pc','pr',[[65.9,73.9]],'local');
add('pu','pm',[[81.5,69.3],[83.1,70.3]],'local');
add('pr','pm',[[73.4,72.7],[74.7,70.9],[78.2,70.9]],'service');
add('pr','pf',[[72.8,79.7],[76.3,83.6],[74.3,86.1],[71.7,88.2],[68.4,84.9]],'service');
add('pt','pf',[[59.2,73.7],[61.8,78.1],[65.8,82.8]],'local');
add('pf','pb',[[70.5,87.2]],'service');
// Harbor circulation follows the streets around the warehouses. A quay is
// connected only through its land-side junction, never across a basin.
add('p_shore','p_ring_w',[portInner(65,538),portInner(130,457),portInner(212,369),portInner(275,307)],'local');
add('p_ring_w','p_curve_join',[portInner(390,239),portInner(447,237),portInner(520,230)],'local');
add('p_ring_w','p_artery_mid',[portInner(400,321),portInner(480,403)],'local');
add('p_artery_mid','p_artery_e',[],'local');
add('p_artery_e','p_artery_end',[portInner(790,662),portInner(930,766),portInner(1075,867)],'local');
add('p_ring_e','p_artery_mid',[portInner(700,305),portInner(642,391)],'local');
add('p_ring_e','p_dock_s',[portInner(878,272),portInner(895,298),portInner(875,339)],'local');
add('p_dock_s','p_artery_e',[],'local');
// Industrial west: block perimeter and its service lane. A blue building grid
// is not a street. Keep the lower frontage separate from the freight viaduct.
add('i_w_upper','i_upper_inner',[industrialWest(425,344),industrialWest(610,384),industrialWest(746,411)],'service');
add('i_upper_inner','i_main_upper',[industrialServiceNorth(185,455),industrialServiceNorth(225,459)],'service');
add('i_top_entry','i_upper_inner',[industrialWest(880,260),industrialWest(862,340),industrialWest(850,399)],'service');
add('i_upper_inner','i_mid_e',[industrialWest(804,512),industrialWest(765,590),industrialWest(718,665)],'service');
add('i_mid_w','isw',[industrialWest(366,695),industrialWest(350,760),industrialWest(341,820)],'service');
add('i_mid_e','i_frontage_e',[industrialWest(684,758),industrialWest(667,818)],'service');
// The south factory perimeter is a real alternative to the highway approach.
// Its curved eastern exit shares the coastal junction; no diagonal through roofs.
add('i_factory_sw','i_factory_se',[industrialFactory(340,711),industrialFactory(470,764),
 industrialFactory(600,819),industrialFactory(740,876),industrialFactory(818,900),
 industrialFactory(858,906),industrialFactory(882,886),industrialFactory(903,850)],'local');
// Seven distinct service corridors, not extra samples of one avenue.
// Narrow alleys have conservative foot-access modes until clearance/public
// access is verified. 'metro' here is foot approach, never a new rail service.
const footAccess=['walk','underground','metro'];
add('i_ne_upper','i_service_n',[industrialDetail(568,301),industrialDetail(630,321),
 industrialDetail(730,353),industrialDetail(825,386)],'service',undefined,footAccess);
add('i_ne_middle','i_service_m',[industrialDetail(470,498),industrialDetail(560,528),
 industrialDetail(660,562),industrialDetail(750,585)],'service',undefined,footAccess);
add('i_ne_lower','i_service_l',[industrialDetail(397,675),industrialDetail(500,711),
 industrialDetail(620,750),industrialDetail(706,777)],'service',undefined,footAccess);
add('i_ne_bottom','i_service_b',[industrialDetail(300,895),industrialDetail(400,932),
 industrialDetail(512,957),industrialDetail(610,974),industrialDetail(690,1017)],'service',undefined,footAccess);
add('i_service_n','i_service_m',[industrialDetail(865,472),industrialDetail(848,539)],
 'service',undefined,footAccess);
add('i_service_m','i_service_l',[industrialDetail(815,658),industrialDetail(792,731)],
 'service',undefined,footAccess);
add('i_service_l','i_service_b',[industrialDetail(755,846),industrialDetail(735,908),
 industrialDetail(718,963),industrialDetail(712,989)],'service',undefined,footAccess);
// Additional surveyed corporate streets. Each follows a named corridor;
// they remain candidates until both master and sector overlays are inspected.
add('cw','c_nw',[C(200,476),C(189,452),C(172,430),C(152,410),C(125,390),C(108,370),C(107,351),C(117,331)],'avenue');
add('c_nw','c_upper',[C(174,268),C(211,242)],'avenue');
add('c_upper','c_boulevard',[C(327,186),C(367,170)],'avenue');
add('c_boulevard','cn',[C(501,159)],'avenue');
add('c_upper','c_lane_nw',[C(263,245),C(255,281)],'local');
add('c_lane_nw','c_lane_ne',[C(322,318),C(368,319)],'local');
add('c_lane_ne','c_lane_c',[C(491,321)],'local');
add('c_lane_c','cn',[C(580,241)],'local');
add('c_lane_c','pw',[C(579,400),C(543,429)],'local');
add('c_lane_nw','c_lane_w',[C(256,357),C(262,391),C(263,451),C(263,478),C(247,480)],'local');
add('c_lane_ne','c_lane_e',[C(389,378),C(390,431)],'local');
add('cw','c_lane_w',[],'local');add('c_lane_w','c_lane_e',[],'local');add('c_lane_e','pw',[],'local');
add('c_lane_w','c_lower_w',[C(241,530),C(241,572),C(280,572),C(280,631),C(280,697)],'local');
add('c_lane_e','c_lower_turn',[C(390,538),C(390,578),C(350,578),C(347,593),C(346,650),C(313,650),C(313,705)],'local');
add('cwm','c_lower_w',[],'local');add('c_lower_w','c_lower_turn',[],'local');add('c_lower_turn','c_lower_e',[],'local');add('c_lower_e','cm',[],'local');
add('c_lower_w','c_south_w',[C(280,794),C(280,846)],'local');
add('c_lower_e','c_south_e',[C(345,764),C(345,816),C(350,860)],'local');
add('cws','c_south_w',[],'local');add('c_south_w','c_south_e',[],'local');add('c_south_e','cms',[],'local');
add('c_south_w','c_bottom_w',[C(280,907),C(270,925),C(270,973)],'local');
add('c_south_e','c_bottom_e',[C(350,910),C(359,933),C(359,979)],'local');
add('c_bottom_w','c_bottom_e',[C(312,1021)],'local');
add('c_bottom_w','c_far_w',[C(270,1078)],'local');
add('c_bottom_e','c_bottom_inner',[],'local');
add('c_bottom_inner','c_far_e',[C(400,1070),C(400,1121)],'local');
add('c_far_w','c_far_e',[C(331,1154)],'local');
add('c_far_e','c_far_main',[],'local');
add('cms','c_far_main',[C(592,935),C(592,960),C(592,1021),C(592,1090)],'local');
add('c_far_main','cml',[C(592,1220),C(592,1280)],'local');
add('c_river_n','c_river_c',[C(815,320),C(815,376)],'local');
add('c_river_c','pe',[C(815,473),C(809,488),C(798,492),C(735,492)],'local');
add('c_river_c','c_river_s',[C(813,499),C(797,530),C(799,570),C(797,610),C(798,650),C(802,674)],'local');
add('c_river_s','cem',[C(895,688),C(950,688)],'local');
// North/east blocks: streets around the footprints, not through the atriums.
add('cn','c_top_c',[C(580,141),C(622,141),C(660,141)],'avenue');
add('c_top_c','c_top_e',[],'avenue');
add('cn','c_north_w',[C(580,181)],'local');
add('c_north_w','c_park_w',[],'local');
add('c_park_w','c_lane_c',[C(580,292)],'local');
add('c_north_w','c_north_c',[C(627,207),C(670,207)],'local');
// The horizontal blue grid inside the tower is not a public street.
// Reach its east side by the perimeter streets, never crossing its footprint.
add('c_top_c','c_north_c',[C(704,180)],'local');
add('c_north_c','c_park_c',[],'local');
add('c_park_w','c_park_c',[C(628,259),C(670,259)],'local');
add('c_park_c','c_river_n',[C(744,260),C(776,264),C(799,271)],'local');
add('c_top_e','c_north_e',[C(813,180)],'local');
add('c_north_e','c_river_n',[C(813,240)],'local');
add('c_river_n','c_grid_ne',[C(860,274)],'local');
add('c_grid_ne','c_grid_e',[C(925,320)],'local');
add('c_grid_e','c_grid_se',[C(925,408)],'local');
add('c_grid_e','c_bank_n',[C(948,375),C(976,375),C(991,378)],'local');
add('cem','c_east_local_n',[],'local');
add('c_east_local_n','c_east_local_s',[riverDetail(274,231),riverDetail(274,308),riverDetail(274,365)],'local');
add('c_east_local_s','c_east_ground',[riverDetail(315,410),riverDetail(391,410)],'local');
// Three distinct river decks. The old cem->swm and ces->swe diagonals were
// roof shortcuts; the new entrances are on the actual avenue junctions.
add('ce','swm',[],'bridge');
add('c_bridge_mid_w','swe',[],'bridge');
// Calle west neighborhood, measured on street_blocks. Its two main avenues
// are connected by the actual bent block streets, not crossing diagonals.
add('s_block_nw','s_block_w1',[],'avenue');
add('s_block_w1','s_block_w2',[],'avenue');
add('s_block_w2','s_block_w3',[streetBlocks(172,535),streetBlocks(140,657)],'avenue');
add('s_block_w3','swe',[streetBlocks(99,842),streetBlocks(76,900)],'avenue');
add('s_block_n','s_block_c1',[],'local');
add('s_block_c1','s_block_c2',[],'local');
add('s_block_w1','s_block_c1',[streetBlocks(260,211)],'local');
add('s_block_c1','s_block_e1',[streetBlocks(531,215),streetBlocks(701,217)],'local');
add('s_block_ne','s_block_e1',[],'local');
add('s_block_e1','s_block_e2',[streetBlocks(826,279)],'local');
add('s_block_w2','s_block_c2',[streetBlocks(262,397)],'local');
add('s_block_c2','s_block_e2',[streetBlocks(558,393),streetBlocks(705,375)],'local');
add('s_block_c2','s_block_c3',[streetBlocks(392,525),streetBlocks(457,656)],'local');
add('s_block_e2','s_block_east',[streetBlocks(898,439)],'local');
add('s_block_w3','s_block_c3',[streetBlocks(242,779),streetBlocks(385,779)],'local');
add('s_block_c3','s_block_e3',[streetBlocks(646,720),streetBlocks(758,665)],'local');
add('s_block_e3','s_block_east',[],'local');
add('s_block_c3','s_block_c4',[],'local');
add('s_block_e3','s_block_e4',[],'local');
add('s_block_c4','s_block_e4',[],'local');
add('s_block_c4','s_block_c5',[streetBlocks(498,989)],'local');
add('s_block_e4','s_block_e5',[],'local');
add('s_block_c5','s_block_e5',[],'local');
add('s_block_c5','s_block_south',[streetBlocks(480,1089)],'local');
// The four main roads now have explicit junction-to-junction graph sections.
// Keep their full surveyed geometry only as a source for rail composition;
// retaining both forms in adjacency would bypass the new turn nodes.
const sectionedRoads = new Set(['cn_pw','cw_pw','cwm_cm','cws_cms','cms_cml','c_lane_c_cn','sws_sc']);
for(const g of graphs)g.edges=g.edges.filter(e=>!sectionedRoads.has(e.edge_id));
for(let i=portals.length-1;i>=0;i--)if(sectionedRoads.has(portals[i].portal_id))portals.splice(i,1);
// Split an explicitly identified junction; never infer turns from every raster
// crossing. Port frontage shares one bay road, not overlapping bypass edges.
function sectionRoad(id,stops,skip=new Set()){
 const original=roads[id];
 const p=original.global_points;
 const indexes=stops.map(n=>p.findIndex(v=>Math.hypot(v[0]-points[n][0],v[1]-points[n][1])<1e-8));
 if(indexes.some((v,i)=>v<0||(i>0&&v<=indexes[i-1])))throw Error(`Junction order mismatch in ${id}`);
 const record=graphs.flatMap(g=>g.edges).find(e=>e.edge_id===id)||portals.find(e=>e.portal_id===id);
 if(!record)throw Error(`Missing road ${id}`);
 for(const g of graphs)g.edges=g.edges.filter(e=>e.edge_id!==id);
 for(let i=portals.length-1;i>=0;i--)if(portals[i].portal_id===id)portals.splice(i,1);
 for(let i=0;i<stops.length-1;i++){
  const sectionId=`${stops[i]}_${stops[i+1]}`;
  if(skip.has(sectionId))continue;
  add(stops[i],stops[i+1],p.slice(indexes[i]+1,indexes[i+1]),record.corridor_kind,sectionId,record.modes);
  const section=graphs.flatMap(g=>g.edges).find(e=>e.edge_id===sectionId)||portals.find(e=>e.portal_id===sectionId);
  section.source_corridor_id=id;
 }
}
function roadChain(parts,from,to){
 const result=[];
 for(const [id,reverse=false] of parts){
  if(!roads[id])throw Error(`Unknown corridor source ${id}`);
  const p=reverse?[...roads[id].global_points].reverse():roads[id].global_points;
  if(result.length&&Math.hypot(result.at(-1)[0]-p[0][0],result.at(-1)[1]-p[0][1])>1e-8)
   throw Error(`Disconnected corridor chain before ${id}; never insert a straight connector`);
  result.push(...(result.length?p.slice(1):p));
 }
 for(const [actual,expected] of [[result[0],points[from]],[result.at(-1),points[to]]])
  if(!actual||!expected||Math.hypot(actual[0]-expected[0],actual[1]-expected[1])>1e-8)
   throw Error(`Corridor chain does not reach ${from} -> ${to}`);
 return result;
}
sectionRoad('pc_pu',['pc','p_shore','port_bay_cross','p_curve_join','spl','p_ring_e','pu']);
sectionRoad('pt_pc',['pt','p_shore','pc'],new Set(['p_shore_pc']));
sectionRoad('spl_pl',['spl','p_curve_join','port_bay_cross','pl'],new Set(['spl_p_curve_join','p_curve_join_port_bay_cross']));
sectionRoad('ss_spl',['ss','port_bay_cross','p_curve_join','spl'],new Set(['port_bay_cross_p_curve_join','p_curve_join_spl']));
sectionRoad('ir_pl',['ir','i_bridge_fork','pl']);
sectionRoad('ir_it',['ir','i_bridge_fork','it'],new Set(['ir_i_bridge_fork']));
sectionRoad('iw_im',['iw','i_top_entry','im']);
sectionRoad('iw_ifw',['iw','i_w_upper','ifw']);
sectionRoad('im_ifm',['im','i_main_upper','ifm']);
sectionRoad('ie_ife',['ie','i_ne_upper','i_ne_middle','i_ne_lower','i_ne_bottom','ife']);
sectionRoad('ifw_ifm',['ifw','i_mid_w','i_mid_e','ifm']);
sectionRoad('ifm_ism',['ifm','i_main_lower','i_pump_turn','ism']);
sectionRoad('isw_ism',['isw','i_frontage_e','i_main_lower','i_pump_turn','ism'],
 new Set(['i_main_lower_i_pump_turn','i_pump_turn_ism']));
sectionRoad('ife_ise',['ife','i_factory_sw','ise']);
sectionRoad('it_isr',['it','i_factory_se','isr']);
sectionRoad('ise_isr',['ise','i_south_cross','i_coast_join','isr']);
sectionRoad('ism_ise',['ism','i_south_cross','ise'],new Set(['i_south_cross_ise']));
sectionRoad('ie_ir',['ie','i_ramp_join','ir']);
sectionRoad('cel_ie',['cel','i_ramp_join','ie'],new Set(['i_ramp_join_ie']));
sectionRoad('ce_sw',['ce','c_bank_n','sw']);
sectionRoad('c_river_s_cem',['c_river_s','c_east_local_n','cem'],new Set(['c_east_local_n_cem']));
sectionRoad('cem_ces',['cem','c_east_ground','c_bridge_mid_w','c_east_curve','ces']);
sectionRoad('cms_ces',['cms','c_south_main','ces']);
sectionRoad('cms_c_far_main',['cms','c_south_main','c_main_bottom','c_far_main'],new Set(['cms_c_south_main']));
sectionRoad('pe_ce',['pe','c_avenue_cross','ce']);
sectionRoad('c_river_c_c_river_s',['c_river_c','c_avenue_cross','c_river_s']);
sectionRoad('ces_cse',['ces','c_ramp_lower','cse']);
sectionRoad('ces_cel',['ces','c_ramp_lower','cel'],new Set(['ces_c_ramp_lower']));
sectionRoad('swm_sm',['swm','s_block_nw','s_block_n','s_block_ne','sm']);
sectionRoad('swe_sc',['swe','s_block_exit','s_block_south','sc']);
sectionRoad('cse_sws',['cse','s_deck_lower','sws']);
sectionRoad('swe_sws',['swe','s_block_exit','s_bank_lower','s_deck_lower','sws'],new Set(['swe_s_block_exit','s_deck_lower_sws']));
// Rail must use the corrected river approach too. This source is not an extra
// surface adjacency edge that would bypass the new junctions.
const railApproach=roadChain([
 ['s_deck_lower_sws',true],['s_bank_lower_s_deck_lower',true],
 ['s_block_exit_s_bank_lower',true],['s_block_exit_s_block_south'],['s_block_south_sc'],
],'sws','sc');
roads.sws_sc={...roads.sws_sc,global_points:railApproach};
const locationNodes={
loc_neon_market:'sm',loc_street_clinic:'sc',loc_hidden_antenna:'sea',
loc_corpo_gate:'cn',loc_corporate_clinic:'cwm',loc_corporate_plaza:'pw',loc_security_archive:'ce',loc_server_atrium:'cem',loc_corporate_transit:'cws',
loc_industrial_fabrication:'iw',loc_industrial_rail:'ir',loc_industrial_plant:'ifm',loc_industrial_pumping:'ism',loc_industrial_scrap:'ise',
loc_port_terminal:'pt',loc_port_container:'pc',loc_port_customs:'pu',loc_port_floodgate:'pl',loc_port_repair:'pr',loc_port_barrier:'pb'};
const stations={cn:'Puerta corporativa',pw:'Plaza central',cws:'Tránsito oeste',ir:'Intercambio industrial',ism:'Complejo de bombeo',sw:'Ribera norte',sm:'Mercado Neón',sc:'Clínica de Calle',pt:'Terminal del puerto',pu:'Aduana',ces:'Ribera corporativa'};
for(const n of Object.keys(stations)){const s=sectorFor(points[n]);const p=local(points[n],s);graph(s).nodes.push({node_id:`metro_${n}`,x:p[0],y:p[1]});points[`metro_${n}`]=points[n];add(n,`metro_${n}`,[],'access',`access_${n}`,['metro']);}
const lines=[];
function line(id,label,color,stops,paths){
 let global_points=[],portal_ids=[],segments=[];
 for(let i=0;i<paths.length;i++){
  const [a,b]=[stops[i],stops[i+1]];
  const p=roadChain(paths[i],a,b);
  const eid=add(`metro_${a}`,`metro_${b}`,p.slice(1,-1),'rail',`${id}_${i}`,['metro'],id);
  const r=roads[eid]; global_points.push(...(global_points.length?p.slice(1):p));
  if(r.from_sector!==r.to_sector)portal_ids.push(eid);
  else{let seg=segments.find(s=>s.sector_id===r.from_sector);if(!seg){seg={sector_id:r.from_sector,road_ids:[],points:[],stations:[],branches:[]};segments.push(seg);}seg.road_ids.push(eid);seg.points.push(...p.map(v=>local(v,r.from_sector)));}
 }
 // A cross-sector service may have only a terminal in a sector: no fabricated local rail needed.
 const global_stations=stops.map(n=>({station_id:`station_${n}`,label:stations[n],x:points[n][0],y:points[n][1]}));
 for(const seg of segments){seg.stations=stops.filter(n=>sectorFor(points[n])===seg.sector_id).map(n=>({station_id:`local_${id}_${n}`,label:stations[n],x:local(points[n],seg.sector_id)[0],y:local(points[n],seg.sector_id)[1]}));}
 lines.push({line_id:id,label,color,global_points,global_stations,portal_ids,segments});
}
line('M1','M1 · Oeste','#82B7AE',['cn','pw','cws','ism','ir'],[
 [['cn_pw']],[['cw_pw',true],['cw_cwm'],['cwm_cws']],
 [['cws_cwl'],['cwl_iw'],['iw_ifw'],['ifw_isw'],['isw_ism']],
 [['ism_ise'],['ife_ise',true],['ie_ife',true],['ie_ir']]]);
line('M2','M2 · Ribera','#AF9BBF',['sw','sm','sc','pt','pu'],[
 [['sw_swm'],['swm_sm']],[['sm_sc']],[['sws_sc',true],['sws_ss'],['ss_pl'],['pl_pt']],
 [['pt_p_shore'],['p_shore_port_bay_cross'],['port_bay_cross_p_curve_join'],['p_curve_join_spl'],['spl_p_ring_e'],['p_ring_e_pu']]]);
line('M3','M3 · Intersector','#B7AF7D',['pw','ces','ir','pt'],[
 [['pw_pe'],['pe_c_avenue_cross'],['c_avenue_cross_c_river_s'],['c_river_s_cem'],['cem_ces']],
 [['ces_cel'],['cel_i_ramp_join'],['i_ramp_join_ir']],[['ir_pl'],['pl_pt']]]);
const catalog=JSON.parse(fs.readFileSync(path.join(definitions,'locations.json'),'utf8').replace(/^\uFEFF/,''));
catalog.global_image='res://assets/maps/v6/city_digital_master_candidate_v1.png';
const images={sector_corporate:'sector_corporate_registration_v2',sector_street:'sector_street_digital_v3',sector_industrial:'sector_industrial_digital_v3',sector_port:'sector_port_digital_v3'};
for(const s of catalog.sectors){const b=bounds[s.sector_id];s.global_bounds=b.map(v=>v/100);s.global_anchor=[b[0]+25,b[1]+25];s.image=`res://assets/maps/v6/${images[s.sector_id]}.png`;}
for(const l of catalog.locations){const n=locationNodes[l.location_id];if(!n)throw Error(`Unmapped location ${l.location_id}`);const s=sectorFor(points[n]);if(s!==l.sector_id)throw Error(`Wrong sector ${l.location_id}`);l.road_node=n;[l.x,l.y]=local(points[n],s);}
const routes={schema_version:1,sectors:graphs,portals,metro_lines:lines};
fs.mkdirSync(output,{recursive:true});
fs.writeFileSync(path.join(output,'locations.json'),JSON.stringify(catalog,null,2)+'\n');
fs.writeFileSync(path.join(output,'map_routes.json'),JSON.stringify(routes,null,2)+'\n');
if(process.argv.includes('--publish')){
 throw Error('Publication blocked: geographic coverage and per-corridor visual acceptance are incomplete. Candidates are saved under design/map_v6/candidate.');
}
console.log(JSON.stringify({status:'CANDIDATE_NOT_PUBLISHED',nodes:graphs.reduce((v,g)=>v+g.nodes.length,0),edges:graphs.reduce((v,g)=>v+g.edges.length,0),portals:portals.length,lines:lines.length,locations:catalog.locations.length}));
