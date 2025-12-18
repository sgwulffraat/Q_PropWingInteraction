function WriteAirfoils(obj,airfoilList,Aircraft,Dir)
%WRITEAIRFOILS create airfoil files in AVL directory

for i = 1:length(airfoilList)
    AF = Airfoil(obj.Controller,airfoilList{i});
    afData = AF.SourceData;
    
    % Check for blunt end 
    % (Initiator Airfoil parsing puts additional 0's at x=c to close the 
    % airfoil, but this does not work for a vortex method such as Xfoil.)

    slopes = diff(afData(1:5,2))./diff(afData(1:5,1)); % Check TE of upper surface
    if abs(slopes(1)) > 2*mean(abs(slopes)) % If TE is far steeper, it's a blunt end
        afData = afData(2:end-1,:); % Remove the 0's at x=c from both sides.
    end
    
    filePath = strcat(Dir.AVLDir,Aircraft.RandomString,'_',airfoilList{i},'.dat');
    fid = fopen(filePath,'w');
    for j = 1:size(afData,1)
        fprintf(fid,'%g %g\n',afData(j,:));
    end
    fclose(fid);
end

end