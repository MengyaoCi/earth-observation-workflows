//---------------------------------------------------------------------------
//the GEE JavaScript code for calculating EVI with Linear Interpolation and Savitzky–Golay filtering method (LI-SG) 
//LI_SG is used for reconstructing high-quality Landsat EVI time series data of 8-day intervals.
//LI-SG first fills missing values in the original Landsat EVI time-series data by linear interpolation and cloud-free Landsat observations.
//Savitzky-Golay filter is used to remove the residual noise in the synthesized time series.
//The program can be used for whole Landsat(TM/ETM/OLI) scene. When processing large areas, it is recommended to apply LI-SG on the Landsat scene one by one.
//Note: this version has calculted the EVI and determined the parameters of SG filter. Users can calculate other vegetation indexes and choose optimal parameters.
//Developed by Yang Chen, Email: yangchen.940407@gmail.com or yangchen0407@mail.bnu.edu.cn
//please cite: Chen, Y., Cao R.Y., Chen, J., Liu, L.C., and Matsushita, B. A practical approach to reconstruct high-quality Landsat EVI time-series data by gap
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
          var before = ee.String(ee.Date(before0).advance(-1, 'day').format('yyyy-MM-dd'));
          return before;
      });
      var img_list_after = date.map(
        function(dat){
          var dat = ee.String(dat);
          var yyyy = dat.slice(0,4);
          var mm = dat.slice(4,6);
          var dd = dat.slice(6,8);
          var before0 = yyyy.cat('-').cat(mm).cat('-').cat(dd);
          var after = ee.String(ee.Date(before0).advance( 1, 'day' ).format('yyyy-MM-dd'));
          return after;
    });
  var num = ee.Number(date.size()).subtract(1);
  var doy = ee.List.sequence(0,num,1);
  var list = doy.map(
    function(i){
      var img = evi_col.filterDate(img_list_before.get(i),img_list_after.get(i)).mean()
                       .set('system:index',date.get(i))
                       .set('system:time_start',ee.Date(img_list_before.get(i)).millis());
      return img;
    })
  var evi_col0 = ee.ImageCollection(list);
  
  // Filling the missing values by linear interpolation
  var evi_col_line1 = linearInterp(evi_col0,30,0);
  var evi_col_line = evi_col_line1.map(function(img){return img.unmask(0).clip(studyarea)});
  
  // Reduce the residual noise in the synthesized EVI time series by the SG filter
  var evi_col_sg = sgsmooth(evi_col_line,'EVI',3,7);
  
  // Choose the EVI band of the output file
  var max_evi = evi_col_sg.qualityMosaic("EVI").select('EVI');
  max_evi = max_evi.where(max_evi.gt(10000),10000)
                   .where(max_evi.lt(-10000),-10000);
  print('max_evi',max_evi);

  // Export data to google drive
  Export.image.toDrive({
    image: max_evi,
    description: 'evimax30m'+i, // The name of output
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

// Fill the gaps in the original EVI time series by linear interpolation
function replace_mask (img, newimg, nodata) 
{
    nodata   = nodata || 0;
    var img_new = img.unmask(newimg);
    var img_new_nodata = img_new.unmask(nodata);
    return img_new_nodata;
}
function addTimeBand (img) 
{
    /** Make sure mask is consistent */
    var mask = img.mask();
    var time = img.metadata('system:time_start').rename("time").mask(mask);
    return img.addBands(time);
}
function linearInterp (imgcol, frame, nodata)
{
    frame  = frame  || 32;
    nodata = nodata || 0;

    var time   = 'system:time_start';
    imgcol = imgcol.map(addTimeBand);

    var maxDiff = ee.Filter.maxDifference(frame * (1000*60*60*24), time, null, time);
    var cond = {leftField:time, rightField:time};
    
    // Images after, sorted in descending order (so closest is last)
    var f1 = ee.Filter.and(maxDiff, ee.Filter.lessThanOrEquals(cond));
    var c1 = ee.Join.saveAll({matchesKey:'after', ordering:time, ascending:false})
               .apply(imgcol, imgcol, f1);
    
    // Images before, sorted in ascending order (so closest is last)
    var f2 = ee.Filter.and(maxDiff, ee.Filter.greaterThanOrEquals(cond));
    var c2 = ee.Join.saveAll({matchesKey:'before', ordering:time, ascending:true})
               .apply(c1, imgcol, f2);
    
    var interpolated = ee.ImageCollection(c2.map(function(img) {
        img = ee.Image(img);
        var before = ee.ImageCollection.fromImages(ee.List(img.get('before'))).mosaic();
        var after  = ee.ImageCollection.fromImages(ee.List(img.get('after'))).mosaic();
        img = img.set('before', null).set('after', null);
        // Constrain after or before no NA values, confirm linear Interp having result
        before = replace_mask(before, after, nodata);
        after  = replace_mask(after , before, nodata);
        
        // Compute the ratio between the image times
        var x1 = before.select('time').double();
        var x2 = after.select('time').double();
        var now = ee.Image.constant(img.date().millis()).double();
        var ratio = now.subtract(x1).divide(x2.subtract(x1));  // This is zero anywhere x1 = x2
        // Compute the interpolated image
        before = before.select(0); // Remove time band now
        after  = after.select(0);
        img    = img.select(0); 
        
        var interp = after.subtract(before).multiply(ratio).add(before).toFloat();
        
        var qc = img.mask().not().rename('qc');
        interp = replace_mask(img, interp, nodata);
        return interp.copyProperties(img, img.propertyNames());
    }));
    return interpolated;
}

// Smooth the interpolation time series by the Savitzky–Golay filter
function sgsmooth (imgCol, band, order, window_size)
{
  var half_window = (window_size - 1)/2;
  var order_range = ee.List.sequence(0,order);
  var k_range = ee.List.sequence(-half_window, half_window);
  var X = ee.Array(k_range.map(
    function (k) { 
      return order_range.map(
        function(o) { 
          return ee.Number(k).pow(o);});}));
  
  var IC0 = imgCol.select(band);
  var size = IC0.size();
  var LIC0 = IC0.toList(size);
  var Bandname = ee.Image(LIC0.get(0)).bandNames();

  // Extend first and last: IC > IC1
  var imgList = IC0.toList(IC0.size());
  var firstvals = imgList.slice(1, half_window+1).reverse();
  var lastvals = imgList.slice(-half_window-1,-1).reverse();
  var IC1 = ee.ImageCollection(firstvals.cat(imgList).cat(lastvals));
  
  // SG
  var array = IC1.toArray().toFloat();    
  return ee.ImageCollection(ee.List.sequence(0, size.subtract(1)).map(
    function(i){
      var Y = array.arraySlice(0, ee.Number(i).int(), ee.Number(i).add(window_size).int());
      var coeffs = ee.Image(X).matrixSolve(Y)
        .arraySlice(0,0,1)
        .arrayProject([1])
        .arrayFlatten([Bandname]);
    
      var img0 = ee.Image(LIC0.get(i));
      return coeffs.set('system:time_start',img0.get('system:time_start'));
  }))
}
