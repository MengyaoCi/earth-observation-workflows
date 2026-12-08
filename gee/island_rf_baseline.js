// Exploratory research script; configure your own assets before running.
// See docs/GEE_EXPERIMENTS.md. Reference-label agreement is not ground-truth accuracy.
// New project only. Shanghai labels are candidate reference labels, not field truth.
var islands=ee.FeatureCollection('projects/YOUR_PROJECT/assets/island_boundaries');
var labels=ee.Image('projects/YOUR_PROJECT/assets/training_labels').select(0).rename('class').toInt();
labels=labels.updateMask(labels.neq(0));
var codes=[11,12,13,14,21,41,42,43,51,52,61,62,63,82];
var bands=['Blue','Green','Red','NIR','SWIR1','SWIR2'];
var features=bands.concat(['NDVI','MNDWI','NDBI','BSI']);
var trainRegion=ee.Geometry.Rectangle([120.8521518,30.691,122.114,31.868],null,false);
var grid=[30,0,0,0,-30,0];
var folder='Thesis_Islands2025_RF90_20261203';
function prep(im){
 var qa=im.select('QA_PIXEL');
 var mask=qa.bitwiseAnd(63).eq(0).and(im.select('QA_RADSAT').eq(0));
 return im.select(['SR_B2','SR_B3','SR_B4','SR_B5','SR_B6','SR_B7'],bands)
 .multiply(0.0000275).add(-0.2).updateMask(mask).copyProperties(im,['system:time_start']);
}
var raw=ee.ImageCollection('LANDSAT/LC08/C02/T1_L2').merge(ee.ImageCollection('LANDSAT/LC09/C02/T1_L2'))
 .filterDate('2025-01-01','2026-01-01');
var empty=ee.Image.constant([0,0,0,0,0,0]).rename(bands).toFloat().updateMask(ee.Image(0));
function observations(region){return raw.filterBounds(region).map(prep).merge(ee.ImageCollection([empty]));}
function makeFeatures(im){
 function ratio(a,b,name){var den=a.add(b);return a.subtract(b).divide(den).updateMask(den.abs().gt(1e-6)).rename(name);}
 var blue=im.select('Blue'),green=im.select('Green'),red=im.select('Red'),nir=im.select('NIR'),sw=im.select('SWIR1');
 return im.addBands([ratio(nir,red,'NDVI'),ratio(green,sw,'MNDWI'),ratio(sw,nir,'NDBI'),ratio(sw.add(red),nir.add(blue),'BSI')]);
}
var trainFeatures=makeFeatures(observations(trainRegion).median());
var ll=ee.Image.pixelLonLat();
var block=ll.select('longitude').multiply(50).floor().multiply(73856093)
 .add(ll.select('latitude').multiply(50).floor().multiply(19349663)).abs().mod(5).toInt();
var training=trainFeatures.addBands(labels).updateMask(block.neq(0)).stratifiedSample({
 numPoints:1000,classBand:'class',region:trainRegion,projection:labels.projection(),seed:20261203,tileScale:4,geometries:true});
var validation=trainFeatures.addBands(labels).updateMask(block.eq(0)).stratifiedSample({
 numPoints:300,classBand:'class',region:trainRegion,projection:labels.projection(),seed:20261204,tileScale:4,geometries:true});
var rf=ee.Classifier.smileRandomForest({numberOfTrees:200,minLeafPopulation:2,bagFraction:0.632,seed:20261203})
 .train({features:training,classProperty:'class',inputProperties:features});
var error=validation.classify(rf).errorMatrix('class','classification',codes);
print('Boundary records (expected 251)',islands.size());
print('Training class counts',training.aggregate_histogram('class'));
print('Validation class counts',validation.aggregate_histogram('class'));
print('Shanghai spatial holdout label agreement; NOT target-island accuracy',error);
print('Shanghai holdout agreement OA',error.accuracy());
Export.table.toDrive({collection:ee.FeatureCollection([ee.Feature(null,{year:2025,trees:200,
 source:'Shanghai 90pct vector-purity labels',scope:'Shanghai spatial holdout; not island validation',
 OA:error.accuracy(),matrix:error.array(),classes:codes,train_n:training.size(),validation_n:validation.size()})]),
 description:'Thesis2025_RF90_diagnostics',folder:folder,fileFormat:'CSV'});
Export.table.toDrive({collection:training.map(function(f){return f.set('role','train');})
 .merge(validation.map(function(f){return f.set('role','spatial_holdout');})),
 description:'Thesis2025_RF90_sample_points',folder:folder,fileFormat:'GeoJSON'});
var bounds=[[3,12],[12,20],[20,27],[27,34],[34,41]];
bounds.forEach(function(y,k){
 var region=ee.Geometry.Rectangle([108,y[0],125,y[1]],null,false);
 var fc=islands.filterBounds(region);
 var obs=observations(region);var med=obs.median();
 var feat=makeFeatures(med);var nobs=obs.select('NIR').count().rename('Nobs').unmask(0);
 var pred=feat.select(features).classify(rf).rename('Class');
 var result=pred.unmask(0).addBands(nobs).toUint16().clipToCollection(islands).clip(region);
 Export.image.toDrive({image:result,description:'Thesis2025_RF90_zone'+k,folder:folder,
 fileNamePrefix:'Islands2025_RF90_Class_Nobs_zone'+k,region:region,crs:'EPSG:6933',crsTransform:grid,
 maxPixels:1e13,fileDimensions:4096,skipEmptyTiles:true,fileFormat:'GeoTIFF'});
 Map.addLayer(pred.remap(codes,ee.List.sequence(1,14)).clipToCollection(fc),
 {min:1,max:14,palette:['286e37','144b32','468741','8caf5a','b4b95f','469b9b','376ec8','69a0e1','dcc864','be9646','c85550','69be69','875a91','af9b82']},'RF90 zone '+k,false);
});
var allObs=observations(islands.geometry(100));
var allFeat=makeFeatures(allObs.median());
var valid=allFeat.select(features).mask().reduce(ee.Reducer.min()).unmask(0).rename('valid');
var qc=valid.addBands(ee.Image(1).rename('total')).addBands(allObs.select('NIR').count().unmask(0).rename('obs'));
var coverage=qc.reduceRegions({collection:islands,reducer:ee.Reducer.sum(),crs:'EPSG:6933',crsTransform:grid,tileScale:4})
 .map(function(f){return f.set('valid_fraction',ee.Number(f.get('valid')).divide(ee.Number(f.get('total'))));});
Export.table.toDrive({collection:coverage,description:'Thesis2025_RF90_island_coverage',folder:folder,fileFormat:'CSV'});
Map.setCenter(117,24,5);
Map.addLayer(islands,{color:'red'},'New local union boundary',true);
print('Class 0 = unclassified / insufficient observations. No data were borrowed from other years.');
print('This is a six-band annual-median RF baseline, not a full CLCD reproduction.');
