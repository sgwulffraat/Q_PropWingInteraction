function Loads = parseResults(AVLDir,FileName)
% parseResults reads the results from the AVL output files and writes them to the Loads data structure
fin = fopen(strcat(AVLDir,FileName,'_stripforces.dat'));
fout = fopen(strcat(AVLDir,FileName,'_stripforces2.dat'),'w');

while ~feof(fin)
   s = fgetl(fin);
   s = strrep(s, '********', '0');
   fprintf(fout,'%s\n',s);
end

fclose(fin);
fclose(fout);

fileString = fileread(strcat(AVLDir,FileName,'_stripforces2.dat')); % Read the data in the file with strip forces
idx = 1;
while true
    [sIdx,eIdx] = regexp(fileString,['(?<=(Surface # ' num2str(idx) ')\s*).*(?=(\s*Surface # ' num2str(idx+1) '))']); % Find the start of a new surface in the result string
    if isempty(sIdx)
        [sIdx,eIdx] = regexp(fileString,['(?<=(Surface # ' num2str(idx) ')\s*).*(?=(---------------------------------------------------------------))']); % Find the start of the last surface in the result string
        if isempty(sIdx)
            break % Break the loop after all surfaces have been evaluated
        end
    end
    surfaceString = fileString(sIdx:eIdx); % Determine the complete string belonging to the current surface

    [sIdx,eIdx] = regexp(surfaceString,'[\w\s()-]*(?=\s*\n)','once'); % Find the indices at the start and end of the surface name 
    surfaceName = removeSpaces(surfaceString(sIdx:eIdx)); % Read the name of the current surface 

    Loads.Surfaces.(surfaceName).CL = findVarInText(surfaceString,'CLsurf'); % Read the lift coefficient of the current surface
    Loads.Surfaces.(surfaceName).CD = findVarInText(surfaceString,'CDsurf'); % Read the drag coefficient of the current surface
    Loads.Surfaces.(surfaceName).CM = findVarInText(surfaceString,'Cmsurf'); % Read the moment coefficient of the current surface

    [sIdx,eIdx] = regexp(surfaceString,'(?<=(C.P.x/c)).*'); % Find the start and end indices of the surface strip data
    dataString = surfaceString(sIdx:eIdx); % Define the surface strip data

    [sIdx,eIdx] = regexp(dataString,'(?<=\n)(\s*-?\d+(.)\d*\s*){11}'); % Retrieve the indices of the first 11 colums of surface data
    surfaceData = cell2mat(arrayfun(@(n) str2num(dataString(sIdx(n):eIdx(n)))',1:length(sIdx),'UniformOutput',false)); % Retrieve the first 11 columns of column surface data

    Loads.Surfaces.(surfaceName).Y = surfaceData(2,:); % Retrieve the global y coordinates of each strip
    Loads.Surfaces.(surfaceName).Chord = surfaceData(3,:); % Retrieve the chord length of each strip
    Loads.Surfaces.(surfaceName).Area = surfaceData(4,:); % Retrieve the area of each strip
    Loads.Surfaces.(surfaceName).Clc = surfaceData(3,:).*surfaceData(8,:); % Determine the Clc of each strip
    Loads.Surfaces.(surfaceName).ai = surfaceData(6,:); % Retrieve the incidence angle of each strip
    Loads.Surfaces.(surfaceName).Cl = surfaceData(8,:); % Retrieve the lift coefficient of each strip
    Loads.Surfaces.(surfaceName).Cd = surfaceData(9,:); % Retrieve the drag coefficient of each strip
    Loads.Surfaces.(surfaceName).Cm = surfaceData(11,:); % Retrieve the moment coefficient of each strip

    idx = idx + 1;
end

end

function value = findVarInText(textString,varName)
[sIdx,eIdx] = regexp(textString,strcat('(?<=','(',varName,')\s*(=)\s*',')[-\d.]*')); % Find the start and end indices of a variable in a string
value = str2double(textString(sIdx:eIdx)); % Retrieve the corresponding value from the string
end

function s = removeSpaces(s)
s = regexprep(s,'[^\w'']',''); %Remove spaces and other non-text characters from a string
end