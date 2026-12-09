//---------------------------------------------------------------------------
//the GEE JavaScript code for calculating the time corresponding to the maximum EVI. 
//The program can be used for whole Landsat(TM/ETM/OLI) scene. 
//Note: this version has calculted the time corresponding to the maximum EVI. Users can calculate the time of other vegetation indexes and choose optimal parameters.
//Developed by #Yang Chen, Email: yangchen.940407@gmail.com or yangchen0407@mail.bnu.edu.cn#
//please cite: #Chen, Y., Cao R.Y., Chen, J., Liu, L.C., and Matsushita, B. A practical approach to reconstruct high-quality Landsat EVI time-series data by gap
//filling and the Savitzky–Golay filter. ISPRS Journal of Photogrammetry and Remote Sensing.#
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
  // Calculate Landsat EVI time series data
  var start_data = ee.Date.fromYMD(i, 1, 1);
  var end_data = ee.Date.fromYMD(i, 12, 31);
  var evi_col;
  
  if(i==1984)
    { start_data = ee.Date.fromYMD(i, 3, 16);
      evi_col = ee.ImageCollection('LANDSAT/LT05/C02/T1_L2')
                    .filterDate(start_data, end_data)
                    .filterBounds(studyarea)
                    //.filter(ee.Filter.lt('CLOUD_COVER', 0))// Remove the image with 100% cloud_cover
                    .map(masksr)
                    .map(addEVI1)
                    .sort('system:time_start');
    }else if(i<1987)
    { evi_col = ee.ImageCollection('LANDSAT/LT05/C02/T1_L2')
                    .filterDate(start_data, end_data)
                    .filterBounds(studyarea)
                    //.filter(ee.Filter.lt('CLOUD_COVER', 0))
                    .map(masksr)
                    .map(addEVI1)
                    .sort('system:time_start');
    }else if(i<2000)
    { evi_col = ee.ImageCollection('LANDSAT/LT05/C02/T1_L2')
                    .filterDate(start_data, end_data)
                    .filterBounds(studyarea)
                    .filter(ee.Filter.lt('CLOUD_COVER', 60))// Remove the image with >40% cloud_cover
                    .map(masksr)
                    .map(addEVI1)
                    .sort('system:time_start');
    }else if(i<2003)
    { evi_col = ee.ImageCollection('LANDSAT/LE07/C02/T1_L2')
                    .filterDate(start_data, end_data)
                    .filterBounds(studyarea)
                    .filter(ee.Filter.lt('CLOUD_COVER', 60))
                    .map(masksr)
                    .map(addEVI1)
                    .sort('system:time_start');
    }else if(i<2012)
    { evi_col = ee.ImageCollection('LANDSAT/LT05/C02/T1_L2')
                    .filterDate(start_data, end_data)
                    .filterBounds(studyarea)
                    .filter(ee.Filter.lt('CLOUD_COVER', 60))
                    .map(masksr)
                    .map(addEVI1)
                    .sort('system:time_start');
    }else if(i==2012)
    { evi_col = ee.ImageCollection('LANDSAT/LE07/C02/T1_L2')
                    .filterDate(start_data, end_data)
                    .filterBounds(studyarea)
                    .filter(ee.Filter.lt('CLOUD_COVER', 60))
                    .map(addEVI1)
                    .sort('system:time_start');
    }else
    { evi_col = ee.ImageCollection('LANDSAT/LC08/C02/T1_L2')
                    .filterDate(start_data, end_data)
                    .filterBounds(studyarea)
                    .filter(ee.Filter.lt('CLOUD_COVER', 60))
                    .map(masksr)
                    .map(addEVI2)
                    .sort('system:time_start');}
                    
  // Generate EVI image list with equal time intervals
  var date = ee.List(evi_col.aggregate_array('system:index')).map(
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
      var img = evi_col.filterDate(img_list_before.get(i),img_list_after.get(i)).mean()
                       .set('system:index',date.get(i))
                       .set('system:time_start',ee.Date(img_list_before.get(i)).millis());
      return img;
    })
  evi_col = ee.ImageCollection(list)
  var evi_col_sg = evi_col.map(
    function(img){
      var date = img.date().format('D');
      doy = ee.Number.parse(date);
      doy = ee.Image(doy).rename("DOY").clip(studyarea).int();
      return img.addBands(doy)});
  
  // Select the time associated with the peak EVI value in the output file
  var max_doy = evi_col_sg.qualityMosaic("EVI").select('DOY');
  print('max_doy',max_doy);

  // Export data to google drive
  Export.image.toDrive({
    image: max_doy,
    description: 'evimaxtime30m'+i, // The name of output
    region: studyarea,
    //region:Subarea,  // You can choose the sub area of one scene
    scale: 30,
    maxPixels: 1e13
  });

  // Export to your own asset
  /*Export.image.toAsset({
      image:max_evi,
      description: 'evimax30m'+i,
      assetId:"evimax",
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

// Calculate EVI
function addEVI1(image) // Calculate Landsat 5/7 EVI
{
  var evi = image.expression(
      '(2.5 * ((NIR - RED) / (NIR + 6 * RED - 7.5 * BLUE + 1)))*10000', {
        'NIR': image.select('SR_B4'),
        'RED': image.select('SR_B3'),
        'BLUE': image.select('SR_B1')
  }).rename('EVI');
  image = image.addBands(evi);
  image = image.select("EVI").toInt(); // contain the only "EVI" band
  var poly = ee.Geometry(image.geometry());
  return image.clip(poly.buffer(-4500))
              .updateMask(image.lte(10000))
              .updateMask(image.gte(-2000));
};

function addEVI2(image) // Calculate Landsat 8 EVI
{
  var evi = image.expression(
      '(2.5 * ((NIR - RED) / (NIR + 6 * RED - 7.5 * BLUE + 1)))*10000', {
        'NIR': image.select('SR_B5'),
        'RED': image.select('SR_B4'),
        'BLUE': image.select('SR_B2')
  }).rename('EVI');
  image = image.addBands(evi);
  image = image.select("EVI").toInt(); // contain the only "EVI" band
  var poly = ee.Geometry(image.geometry());
  return image.clip(poly.buffer(-4500))
              .updateMask(image.lte(10000))
              .updateMask(image.gte(-2000));
};
