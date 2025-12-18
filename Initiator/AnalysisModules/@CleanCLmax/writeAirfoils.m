function writeAirfoils(obj,Input,runtype)
%WRITEAIRFOILS create airfoil files in AVL directory

% runtype = 'Xfoil';

switch runtype

    case 'AVL'
   
    Dir = Input.AVLDir;                                                     %Retrieve AVL directory path

    case 'Xfoil'
    Dir = Input.XFOILDir;       
    otherwise           
end   

%airfoilDir = Input.airfoilDir;

for i = 1:length(Input.airfoilList)
    
%   afData = Airfoil.getDatFile(Input.airfoilList{i},airfoilDir);
    AF = Airfoil(obj.Controller,Input.airfoilList{i});
    afData = AF.SourceData;
    
    
    filePath = strcat(Dir,obj.Data.FileId,'_',Input.airfoilList{i},'.dat');
    fid = fopen(filePath,'w');
    for j = 1:size(afData,1)
        fprintf(fid,'%g %g\n',afData(j,:));
    end
    fclose(fid);
end

end