// Exploratory research script; configure your own assets before running.
// See docs/GEE_EXPERIMENTS.md. Reference-label agreement is not ground-truth accuracy.
// CLCD-label transfer experiment. Shanghai ecosystem labels are auxiliary only.
var islands=ee.FeatureCollection('projects/YOUR_PROJECT/assets/island_boundaries');
var points=ee.FeatureCollection('projects/YOUR_PROJECT/assets/reference_sample_points');
var codes=[1,2,3,4,5,6,7,8,9], bands=['Blue','Green','Red','NIR','SWIR1','SWIR2'];
var names=['Cropland','Forest','Shrub','Grassland','Water','SnowIce','Barren','Impervious','Wetland'];
var folder='Thesis_CLCDtransfer2025_20261203';
var raw=ee.ImageCollection('LANDSAT/LC08/C02/T1_L2').merge(ee.ImageCollection('LANDSAT/LC09/C02/T1_L2')).filterDate('2025-01-01','2026-01-01');
var empty=ee.Image.constant([0,0,0,0,0,0]).rename(bands).toFloat().updateMask(ee.Image(0)).set('system:time_start',ee.Date('2025-01-01').millis());
function obs(region){return raw.filterBounds(region).map(function(im){return im.select(['SR_B2','SR_B3','SR_B4','SR_B5','SR_B6','SR_B7'],bands).multiply(.0000275).add(-.2).updateMask(im.select('QA_PIXEL').bitwiseAnd(63).eq(0).and(im.select('QA_RADSAT').eq(0))).toFloat().copyProperties(im,['system:time_start']);}).merge(ee.ImageCollection([empty]));}
var features=bands.concat(['NDVI','MNDWI','NDBI','BSI']);
[1,2,3,4].forEach(function(q){bands.forEach(function(b){features.push('Q'+q+'_'+b);});});
function composite(o){var m=o.median();function ratio(a,b,n){var d=a.add(b);return a.subtract(b).divide(d).updateMask(d.abs().gt(1e-6)).rename(n);}var b=m.select('Blue'),g=m.select('Green'),r=m.select('Red'),n=m.select('NIR'),s=m.select('SWIR1');var f=m.addBands([ratio(n,r,'NDVI'),ratio(g,s,'MNDWI'),ratio(s,n,'NDBI'),ratio(s.add(r),n.add(b),'BSI')]);[1,2,3,4].forEach(function(q){f=f.addBands(o.filter(ee.Filter.calendarRange(q*3-2,q*3,'month')).merge(ee.ImageCollection([empty])).median().unmask(m).rename(bands.map(function(b){return 'Q'+q+'_'+b;})));});return f;}
var zones=[[3,12],[12,20],[20,27],[27,34],[34,41]], all=ee.FeatureCollection([]);
zones.forEach(function(z){var region=ee.Geometry.Rectangle([108,z[0],125,z[1]],null,false);var p=points.filterBounds(region);all=all.merge(composite(obs(region)).select(features).sampleRegions({collection:p,properties:['class','fold','island_id'],projection:ee.Projection('EPSG:4326',[0.0002694945852358565,0,108.32617570000002,0,-0.0002694945852358565,40.527792500593385]),tileScale:8,geometries:false}));});
function balanced(fc,limit){var out=ee.FeatureCollection([]);codes.forEach(function(c){out=out.merge(fc.filter(ee.Filter.eq('class',c)).randomColumn('rand',20261203).sort('rand').limit(limit));});return out;}
var train=balanced(all.filter(ee.Filter.neq('fold',0)),2000), valid=balanced(all.filter(ee.Filter.eq('fold',0)),500);
var rf=ee.Classifier.smileRandomForest({numberOfTrees:150,minLeafPopulation:2,maxNodes:512,bagFraction:.632,seed:20261203}).train({features:train,classProperty:'class',inputProperties:features});
var checked=valid.classify(rf), err=checked.errorMatrix('class','classification',codes);
print('Training counts',train.aggregate_histogram('class'));print('Whole-island holdout counts',valid.aggregate_histogram('class'));print('Whole-island holdout CLCD agreement (not independent truth)',err);print('Holdout agreement OA',err.accuracy());
var diagnostics=ee.FeatureCollection([ee.Feature(null,{year:2025,OA:err.accuracy(),matrix:err.array(),codes:codes,names:names,train_n:train.size(),valid_n:valid.size(),train_counts:train.aggregate_histogram('class'),valid_counts:valid.aggregate_histogram('class'),scope:'Whole-island holdout; homogeneous CLCD reference labels; not area-weighted ground accuracy',missing_reference_classes:'6 SnowIce; 9 Wetland',warning:'Grassland has no homogeneous samples in holdout fold; shrub samples scarce'})]);
Export.table.toDrive({collection:diagnostics,description:'CLCD2025_island_holdout_diagnostics',folder:folder,fileFormat:'CSV'});
Export.table.toDrive({collection:checked,description:'CLCD2025_holdout_predictions',folder:folder,fileFormat:'CSV'});
// Trial exports predict ALL island pixels, including covered islands, to inspect transfer.
// These are model predictions, not a mosaic retaining original CLCD.
var crs='PROJCS["WGS 84 / NSIDC EASE-Grid 2.0 Global",GEOGCS["WGS 84",DATUM["WGS_1984",SPHEROID["WGS 84",6378137,298.257223563]],PRIMEM["Greenwich",0],UNIT["degree",0.0174532925199433]],PROJECTION["Cylindrical_Equal_Area"],PARAMETER["standard_parallel_1",30],PARAMETER["central_meridian",0],PARAMETER["false_easting",0],PARAMETER["false_northing",0],UNIT["metre",1]]';
zones.forEach(function(z,k){var region=ee.Geometry.Rectangle([108,z[0],125,z[1]],null,false), o=obs(region), f=composite(o);var pred=f.select(features).classify(rf).rename('Class');var conf=f.select(features).classify(rf.setOutputMode('MULTIPROBABILITY')).arrayReduce(ee.Reducer.max(),[0]).arrayGet([0]).multiply(10000).round().rename('RFvote10000');var result=pred.unmask(0).addBands(conf.unmask(0)).addBands(o.select('NIR').count().unmask(0).rename('Nobs')).toUint16().clipToCollection(islands).clip(region);Export.image.toDrive({image:result,description:'CLCD2025_transfer_trial_zone'+k,folder:folder,fileNamePrefix:'CLCD2025_transfer_trial_Class_Vote_Nobs_zone'+k,region:region,crs:crs,crsTransform:[30,0,0,0,-30,0],maxPixels:1e13,fileDimensions:4096,skipEmptyTiles:true,fileFormat:'GeoTIFF'});});
Map.setCenter(117,24,5);Map.addLayer(islands,{color:'red'},'251 islands');
print('Class 0 = no valid prediction. RF vote is not calibrated accuracy. Classes 6 and 9 cannot be learned without reference samples.');
