function writeAirfoil(obj,airfoil,airfoilFile)
% Function to write the airfoil coordinates to a file
% Airfoil given as [x,upper,lower], from LE to TE.

dataLength = size(airfoil,1);

%open new file and write data
fid = fopen(airfoilFile,'wt');

%write header
fprintf(fid, '%% Root airfoil designed for specific aircraft by WingRefinement module\n');
fprintf(fid, '%% Airfoil is overwritten during each design loop\n');

%write number of data points
fprintf(fid, '%f %f\n',dataLength,dataLength);

%indicate upper surface
fprintf(fid, '%% UPPER SURFACE\n');

%print upper surface data (in reverse order)
for i=0:dataLength-1
    fprintf(fid, '%f %f\n', airfoil(dataLength-i,1), airfoil(dataLength-i,2));
end

%indicate lower surface
fprintf(fid, '%% LOWER SURFACE\n');

%print lower surface data (in reverse order)
for i=1:dataLength
    fprintf(fid, '%f %f\n', airfoil(i,1), airfoil(i,3));
end

fclose(fid);

end