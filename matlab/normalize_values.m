function normalized = normalize_values(values, nodata)
% AI-assisted refactor of the research raster-normalization concept.
% Array utility only: does not read/write GeoTIFF or preserve CRS metadata.
% Constant valid cells become zero; invalid cells remain NaN.
arguments
    values {mustBeNumeric}
    nodata (1,:) double = [-32768, -2147483647]
end
values = double(values);
values(ismember(values,nodata) | ~isfinite(values)) = NaN;
normalized = NaN(size(values));
valid = isfinite(values);
if ~any(valid(:)), return; end
lo = min(values(valid)); hi = max(values(valid));
if hi == lo
    normalized(valid) = 0;
else
    normalized(valid) = 100*(values(valid)-lo)/(hi-lo);
end
end
