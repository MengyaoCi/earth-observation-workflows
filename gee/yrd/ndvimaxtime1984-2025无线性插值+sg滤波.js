//---------------------------------------------------------------------------
//the GEE JavaScript code for calculating the time corresponding to the maximum NDVI. 
//The program can be used for whole Landsat(TM/ETM/OLI) scene. 
//Note: this version has calculted the time corresponding to the maximum NDVI. Users can calculate the time of other vegetation indexes and choose optimal parameters.
//Developed by Yang Chen, Email: yangchen.940407@gmail.com or yangchen0407@mail.bnu.edu.cn
//please cite: Chen, Y., Cao R.Y., Chen, J., Liu, L.C., and Matsushita, B. A practical approach to reconstruct high-quality Landsat NDVI time-series data by gap
//filling and the Savitzky–Golay filter. ISPRS Journal of Photogrammetry and Remote Sensing.
//---------------------------------------------------------------------------

// Main procedure
var geometry = 
    /* color: #898989 */
    /* displayProperties: [
      {
        "type": "rectangle"
      }
    ] */
    ee.Geometry.Polygon(
        [[[114.56426632233223, 35.2955027004161],
          [114.56426632233223, 26.878582489142996],
          [123.38628780670723, 26.878582489142996],
          [123.38628780670723, 35.2955027004161]]], null, false);
var studyarea = geometry;

var start_year = 1984;// Start year of processing time
var end_year = 2025;// End year of processing time


for(var i = start_year; i< (end_year + 1); i++)
{
  // Calculate Landsat NDVI time series data
  var start_data = ee.Date.fromYMD(i, 1, 1);
  var end_data = ee.Date.fromYMD(i, 12, 31);
  var ndvi_col;
  
  if(i==1984)
    { start_data = ee.Date.fromYMD(i, 3, 16);
      ndvi_col = ee.ImageCollection('LANDSAT/LT05/C02/T1_L2')
                    .filterDate(start_data, end_data)
                    .filterBounds(studyarea)
                    //.filter(ee.Filter.lt('CLOUD_COVER', 0))// Remove the image with 100% cloud_cover
                    .map(masksr)
                    .map(addNDVI1)
                    .sort('system:time_start');
    }else if(i<1987)
    { ndvi_col = ee.ImageCollection('LANDSAT/LT05/C02/T1_L2')
                    .filterDate(start_data, end_data)
                    .filterBounds(studyarea)
                    //.filter(ee.Filter.lt('CLOUD_COVER', 0))
                    .map(masksr)
                    .map(addNDVI1)
                    .sort('system:time_start');
    }else if(i<2000)
    { ndvi_col = ee.ImageCollection('LANDSAT/LT05/C02/T1_L2')
                    .filterDate(start_data, end_data)
                    .filterBounds(studyarea)
                    .filter(ee.Filter.lt('CLOUD_COVER', 60))// Remove the image with >40% cloud_cover
                    .map(masksr)
                    .map(addNDVI1)
                    .sort('system:time_start');
    }else if(i<2003)
    { ndvi_col = ee.ImageCollection('LANDSAT/LE07/C02/T1_L2')
                    .filterDate(start_data, end_data)
                    .filterBounds(studyarea)
                    .filter(ee.Filter.lt('CLOUD_COVER', 60))
                    .map(masksr)
                    .map(addNDVI1)
                    .sort('system:time_start');
    }else if(i<2012)
    { ndvi_col = ee.ImageCollection('LANDSAT/LT05/C02/T1_L2')
                    .filterDate(start_data, end_data)
                    .filterBounds(studyarea)
                    .filter(ee.Filter.lt('CLOUD_COVER', 60))
                    .map(masksr)
                    .map(addNDVI1)
                    .sort('system:time_start');
    }else if(i==2012)
    { ndvi_col = ee.ImageCollection('LANDSAT/LE07/C02/T1_L2')
                    .filterDate(start_data, end_data)
                    .filterBounds(studyarea)
                    .filter(ee.Filter.lt('CLOUD_COVER', 60))
                    .map(addNDVI1)
                    .sort('system:time_start');
    }else
    { ndvi_col = ee.ImageCollection('LANDSAT/LC08/C02/T1_L2')
                    .filterDate(start_data, end_data)
                    .filterBounds(studyarea)
                    .filter(ee.Filter.lt('CLOUD_COVER', 60))
                    .map(masksr)
                    .map(addNDVI2)
                    .sort('system:time_start');}
                    
  // Generate NDVI image list with equal time intervals
  var date = ee.List(ndvi_col.aggregate_array('system:index')).map(
    function(list){
      var str = ee.String(list);
      return str.slice(12,20)}).distinct();
      var img_list_before = date.map(
        function(dat){
          var dat = ee.String(dat);
          var yyyy = dat.slice(0,4);
          var mm = dat.slice(4,6);
          var dd = dat.slice(6,8);
          var before0 = yyyy.cat('-').cat(mm).cat('-').cat(dd);
          var before = ee.String(ee.Date(before0).advance( -1, 'day' ).format('yyyy-MM-dd'));
          return before;
        })
      var img_list_after = date.map(
        function(dat){
          var dat = ee.String(dat);
          var yyyy = dat.slice(0,4);
          var mm = dat.slice(4,6);
          var dd = dat.slice(6,8);
          var before0 = yyyy.cat('-').cat(mm).cat('-').cat(dd);
          var after = ee.String(ee.Date(before0).advance( 1, 'day' ).format('yyyy-MM-dd'));
          return after;
        })
  var num = ee.Number(date.size()).subtract(1);
  var doy = ee.List.sequence(0,num,1);
  var list = doy.map(
    function(i){
      var img = ndvi_col.filterDate(img_list_before.get(i),img_list_after.get(i)).mean()
                        .set('system:index',date.get(i))
                        .set('system:time_start',ee.Date(img_list_before.get(i)).millis());
      return img;
    })
  ndvi_col = ee.ImageCollection(list)
  var ndvi_col_sg = ndvi_col.map(
    function(img){
      var date = img.date().format('D');
      doy = ee.Number.parse(date);
      doy = ee.Image(doy).rename("DOY").clip(studyarea).int();
      return img.addBands(doy)});
  
  // Select the time associated with the peak NDVI value in the output file
  var max_doy = ndvi_col_sg.qualityMosaic("NDVI").select('DOY');
  print('max_doy',max_doy);

  // Export data to google drive
  Export.image.toDrive({
    image: max_doy,
    description: 'ndvimaxtime30m'+i, // The name of output
    region: studyarea,
    //region:Subarea,  // You can choose the sub area of one scene
    scale: 30,
    maxPixels: 1e13
  });

  // Export to your own asset
  /*Export.image.toAsset({
      image:max_ndvi,
      description: 'ndvimax30m'+i,
      assetId:"ndvimax",
      region:studyarea,
      scale:30,
      maxPixels:1e13
    });*/
}

//Functions
// QA_PIXEL band (CFMask) to mask unwanted pixels.
function masksr(image) 
{
  var qaMask = image.select('QA_PIXEL').bitwiseAnd(parseInt('11111', 2)).eq(0); // Remove the cloud
  var saturationMask = image.select('QA_RADSAT').eq(0); // Remove the water

  // Apply the scaling factors to the appropriate bands.
  var opticalBands = image.select('SR_B.').multiply(0.0000275).add(-0.2);

  // Replace the original bands with the scaled ones and apply the masks.
  return image.addBands(opticalBands, null, true)
              .updateMask(qaMask)
              .updateMask(saturationMask);
}

// Calculate NDVI
function addNDVI1(image) // Calculate Landsat 5/7 NDVI
{
  var ndvi = image.normalizedDifference(['SR_B4', 'SR_B3']).multiply(10000).rename('NDVI');
  image = image.addBands(ndvi);
  image = image.select("NDVI").toInt(); // Contain the only "NDVI" band
  return image.clip(studyarea)
              .updateMask(image.lte(10000))
              .updateMask(image.gte(-2000));
};

function addNDVI2(image) // Calculate Landsat 8 NDVI
{
  var ndvi = image.normalizedDifference(['SR_B5', 'SR_B4']).multiply(10000).rename('NDVI');
  image = image.addBands(ndvi);
  image = image.select("NDVI").toInt();
  return image.clip(studyarea)
              .updateMask(image.lte(10000))
              .updateMask(image.gte(-2000));
};
