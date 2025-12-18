
worldmap([-20 90],[-50 60]);
%axesm ('eqdcylin', 'Frame', 'on', 'Grid', 'on');
%load coastlines
%plotm(coastlat, coastlon)
%[latcells, loncells] = polysplit(coastlat, coastlon);
%geoshow('landareas.shp','FaceColor',[0.5 0.7 0.5])
%geoshow('worldcities.shp','Marker','.','Color','red')
bordersm('countries', 'facecolor', [0.5 0.7 0.5]);

lat = 52.22;
lon = 4.54;
radius = 2037;
circlem(lat,lon,radius)
geoshow(lat, lon, 'DisplayType', 'Point', 'Marker', '.', 'Color', 'red');