function [Yle_wing,Spanloading,CL] = AVLHighLift(obj,Input,CLa,AOA,FlapGeom,Claf_HighLift)

fileName = [obj.Data.FileId '_aircraft_HIGHLIFT.avl'];
AVLDir = Input.AVLDir;                                                     % Retrieve AVL directory path
%% Write Airfoils to AVL directory - Clean Airfoils
for i = 1:length(Input.airfoilList)
    AF = Airfoil(obj.Controller,Input.airfoilList{i});
    afData = AF.SourceData;
    filePath = strcat(AVLDir,obj.Data.FileId,'_',Input.airfoilList{i},'.dat');
    fid = fopen(filePath,'w');
    for j = 1:size(afData,1)
        fprintf(fid,'%g %g\n',afData(j,:));
    end
    fclose(fid);
end
%% Write Airfoils to AVL directory - Clean Airfoils at spanwise junction where the flap starts and ends
FlapPositionReshape = reshape(FlapGeom.FlapPosition',1,size(FlapGeom.FlapPosition,1)*2);
AFmat_clean = FlapGeom.AFmat_clean;
AFmat_Junction = zeros(size(AFmat_clean,1),length(FlapPositionReshape)*2);

% Empty vectors for the next loop cycle
AFmatrixY  = zeros(1,size(AFmat_clean,1));
AFmatrixX  = zeros(1,size(AFmat_clean,1));
for i = 1:length(FlapPositionReshape)
    SpanwiseLocation = FlapPositionReshape(i);
    for kk = 1:size(AFmat_clean,1)
        Vec2 = AFmat_clean(kk,2:2:end);
        AFmatrixY(kk) = interp1(Input.SectionPosition,Vec2,SpanwiseLocation,'linear','extrap');
        Vec3 = AFmat_clean(kk,1:2:end);
        AFmatrixX (kk) = interp1(Input.SectionPosition,Vec3,SpanwiseLocation,'linear','extrap');
    end
    
    % Scale for thickness ratios
    if isfield(Input,'TcRatios') && ~isempty(Input.TcRatios)
        V = AFmatrixY';
        %Calculate Airfoil Thickness
        if mod(length(V),2) == 0
            t_c = max(abs(V(1:end/2) - fliplr(V(end/2+1:end))));
        else
            t_c = max(abs(V(1:floor(end/2)) - fliplr(V(ceil(end/2)+1:end))));
        end
        TcRatio = interp1(Input.SectionPosition,Input.TcRatios,SpanwiseLocation,'linear','extrap');
        AFmatrixY = (V * (TcRatio/t_c))';
    end
    AFmat_CleanJunction = [AFmatrixX'   AFmatrixY'];
    AFmat_Junction(:,[2*i-1,2*i]) = AFmat_CleanJunction;
end

for i = 1:length(FlapPositionReshape)
    Junction_Airfoil = AFmat_Junction(:,[2*i-1,2*i]);
    Junction_Airfoil_name  = strcat(obj.Data.FileId,'_','JunctionAirfoil',num2str(i),'.dat');
    FlapGeom.Junction_Airfoil_name{i} = Junction_Airfoil_name;
    filePath = strcat(AVLDir,Junction_Airfoil_name);
    fid = fopen(filePath,'w');
    for j = 1:size(Junction_Airfoil,1)
        fprintf(fid,'%g %g\n',afData(j,:));
    end
    fclose(fid);
end
%% Write Airfoils to AVL directory - Main of Flap
for i = 1:length(FlapGeom.FlapChords)
    afDataMainFlap = FlapGeom.AFdata_FlapMain(:,[2*i-1,2*i]);
    MainFlapName  = strcat(obj.Data.FileId,'_','MainFlap',num2str(i),'.dat');
    FlapGeom.MainFlapName{i} = MainFlapName;
    filePath = strcat(AVLDir,MainFlapName);
    fid = fopen(filePath,'w');
    for j = 1:size(afDataMainFlap,1)
        fprintf(fid,'%g %g\n',afData(j,:));
    end
    fclose(fid);
end
%% Write Airfoils to AVL directory - Flap
for i = 1:length(FlapGeom.FlapChords)
    afDataFlap = FlapGeom.AFdata_Flap(:,[2*i-1,2*i]);
    FlapName = strcat(obj.Data.FileId,'_','Flap',num2str(i),'.dat');
    FlapGeom.FlapName{i} = FlapName;
    filePath = strcat(AVLDir,FlapName);
    fid = fopen(filePath,'w');
    for j = 1:size(afDataFlap,1)
        fprintf(fid,'%g %g\n',afData(j,:));
    end
    fclose(fid);
end
%% Determine number of required AVL surfaces
if length(Input.Surface.Section) == 2;                                     % Straight Wing
    if FlapGeom.FlapPosition(end,end)==1                                   % Trailing edge flap ends at the wing tip
        NumberOfSurfaces =  3*size(FlapGeom.FlapPosition,1);
    else                                                                   % Trailing edge flap does not end at the wing tip
        NumberOfSurfaces = 1 + 3*size(FlapGeom.FlapPosition,1);
    end
else                                                                       % Kinked wing
    KinkLocation = Input.SectionPosition(2);
    
    %KinkonFlap = any(KinkLocation>FlapGeom.FlapPosition(:,1) & KinkLocation<FlapGeom.FlapPosition(:,2));
    KinkonFlapEdge = any(KinkLocation==FlapGeom.FlapPosition(:,1) | KinkLocation==FlapGeom.FlapPosition(:,2));
    
    FlapsInboard = sum(any( FlapGeom.FlapPosition(:,2) <= KinkLocation));
    FlapsOutboard = size(FlapGeom.FlapPosition,1) - FlapsInboard;
    
    if KinkonFlapEdge == 1                                                 % Kink intersects with one or more flap edges
        
        if sum(KinkLocation == FlapPositionReshape)==1                     % One flap edge  intersects
            
            if FlapGeom.FlapPosition(end,end)==1                           % Trailing edge flap ends at the wing tip
                NumberOfSurfaces =  3*FlapsInboard + 3*FlapsOutboard;
            else                                                           % Trailing edge flap does not end at the wing tip
                NumberOfSurfaces = 1 + 3*FlapsInboard + 3*FlapsOutboard;
            end
            
        else                                                               % Two flap edges intersect
            if FlapGeom.FlapPosition(end,end)==1                           % Trailing edge flap ends at the wing tip
                NumberOfSurfaces =  3*FlapsInboard + 3*FlapsOutboard  -1;
            else                                                           % Trailing edge flap does not end at the wing tip
                NumberOfSurfaces =  3*FlapsInboard + 3*FlapsOutboard;
            end
        end
        
    else                                                                   % Kink is inbetween flap segments
        if FlapGeom.FlapPosition(end,end)==1                               % Trailing edge flap ends at the wing tip
            NumberOfSurfaces = 1+ 3*FlapsInboard + 3*FlapsOutboard;
        else                                                               % Trailing edge flap does not end at the wing tip
            NumberOfSurfaces = 2 + 3*FlapsInboard + 3*FlapsOutboard;
        end
    end
end
%% Create wing surfaces
Claf =roundn(CLa/(2*pi),-3);
Claf_Clean  = roundn(FlapGeom.Claf_Clean/(2*pi),-3);
Claf_HighLift =roundn(Claf_HighLift/(2*pi),-3);


FlapPositionReshape
FlapGeom.Chord_Clean
FlapGeom.FlapChords

X_CleanCoordinates = zeros(1,length(Input.Surface.Section));
Z_CleanCoordinates = zeros(1,length(Input.Surface.Section));
Ainc_vec = zeros(1,length(Input.Surface.Section));

for bb = 1:length(Input.Surface.Section)
    X_CleanCoordinates(bb)= Input.Section(bb).Position(1);
    Z_CleanCoordinates(bb)= Input.Section(bb).Position(3);
    Ainc_vec(bb)= Input.Section(bb).Ainc;
end

Ainc  = interp1(Input.SectionPosition,Ainc_vec,FlapPositionReshape,'linear','extrap');
X_flapcoordinates = interp1(Input.SectionPosition,X_CleanCoordinates,FlapPositionReshape,'linear','extrap');
Z_flapcoordinates = interp1(Input.SectionPosition,Z_CleanCoordinates,FlapPositionReshape,'linear','extrap');

AVLsurface = struct;

for  jj =  1:NumberOfSurfaces
    
    for ii =1:2
        AVLsurface{jj}.SurfaceName(ii) = cellstr(strcat('Surface',num2str(jj)));
    end
    
end


%% Write Input file to AVL directory
fid = fopen(strcat(AVLDir,fileName),'w');
fprintf(fid,'%s\n','High Lift Wing');
fprintf(fid,'# Mach\n%g\n',Input.Mach);
fprintf(fid,'# IYsym IZsym Zsym\n%i %i %g\n',Input.Symmetry);
fprintf(fid,'# Sref Cref Bref\n%g %g %g\n',Input.Reference);
fprintf(fid,'# Xref Yref Zref\n%g %g %g\n\n',Input.GeoRef);


fprintf(fid,'SURFACE\n%s\n','High Lift Wing (Root)');
fprintf(fid,'# Nchord Cspace Nspan Sspace\n%i %i %i %i\n',8,1,10,1);
fprintf(fid,'COMPONENT\n%g\n',1);
fprintf(fid,'ANGLE\n%g\n',Input.Surface.Orientation(2));

for j = 1:length(Input.Surface.Section)
    fprintf(fid,'SECTION\n# Xle Yle Zle Chord Ainc\n');
    fprintf(fid,'%g %g %g %g %g\n',Input.Section(j).Position,Input.Section(j).Chord,Input.Section(j).Ainc);
    fprintf(fid,'CLAF\n%g\n',Claf(j));
    fprintf(fid,'AFILE\n%s_%s\n',obj.Data.FileId,Input.Section(j).Afile);
    fprintf(fid,'\n');
end
fclose(fid);



%% Create Key file
fid = fopen(strcat(AVLDir,obj.Data.FileId,'_run.key'),'w');
fprintf(fid,'%s %s \n','LOAD',fileName);
fprintf(fid,'%s \n','OPER');
fprintf(fid,'%s \n','M');
fprintf(fid,'%s \n','MN');
fprintf(fid,'%0.5f \n',Input.Mach);
fprintf(fid,'%s \n',' ');
fprintf(fid,'%s \n','A');
fprintf(fid,'%s \n','A');
fprintf(fid,'%0.5f \n',AOA);
fprintf(fid,'%s \n','X');
fprintf(fid,'%s  %s \n','FS', strcat(obj.Data.FileId,'_out.dat'));
fprintf(fid,'%s  %s \n','FT', strcat(obj.Data.FileId,'_total.dat'));
fprintf(fid,'%s \n',' ');
fprintf(fid,'%s \n',' ');
fprintf(fid,'%s \n','QUIT');
fclose(fid);
%% Run AVL
cd(AVLDir);
if ispc
    [~,~] = jsystem(sprintf('avl<%s_run.key>NUL',obj.Data.FileId));
elseif ismac
    setenv('GFORTRAN_STDIN_UNIT', '5')
    setenv('GFORTRAN_STDOUT_UNIT', '6')
    setenv('GFORTRAN_STDERR_UNIT', '0')
    setenv('DYLD_LIBRARY_PATH', '/usr/local/bin')
    [~,~] = jsystem(sprintf('./avl_maci64<%s_run.key>/dev/null',obj.Data.FileId));
    setenv('GFORTRAN_STDIN_UNIT', '-1')
    setenv('GFORTRAN_STDOUT_UNIT', '-1')
    setenv('GFORTRAN_STDERR_UNIT', '-1')
elseif isunix
    % workaround for bug,
    % source: www.mathworks.co.uk/matlabcentral/answers/44388#answer_56185
    setenv('GFORTRAN_STDIN_UNIT', '5')
    setenv('GFORTRAN_STDOUT_UNIT', '6')
    setenv('GFORTRAN_STDERR_UNIT', '0')
    [~,~] = jsystem(sprintf('./avl_glnxa64<%s_run.key>/dev/null',obj.Data.FileId));
    setenv('GFORTRAN_STDIN_UNIT', '-1')
    setenv('GFORTRAN_STDOUT_UNIT', '-1')
    setenv('GFORTRAN_STDERR_UNIT', '-1')
else
    error('AVL not available on this machine');
end

cd(strcat('..',filesep,'..'));

A = importdata(strcat(AVLDir,obj.Data.FileId,'_out.dat'),' ' ,20);
Spanloading(1,:) = A.data(:,8);
Yle_wing = A.data(:,2);

% Remove any NaN values in AVL output
Yle_wing(isnan(Yle_wing)) = [];
Spanloading(isnan(Spanloading)) = [];

% Fix the Spanloading at the root
Spanloading(1,1) = interp1(Yle_wing(2:end),Spanloading(2:end),0,'linear','extrap');

% Retrieve inviscid CL from AVL output file
f = fopen(strcat(AVLDir,obj.Data.FileId,'_total.dat'));

% Go through the file...
while true
    % Get a line
    line = fgetl(f);
    
    % Have we reached the end of the file? Get out then
    if line == -1
        break
    end
    
    % If we find a line with the Alpha string in it...
    if ~isempty(strfind(line, 'CLtot'))
        
        % Strip out all spaces
        line = strrep(line, ' ', '');
        
        % Find the pattern discussed above
        cel = regexp(line, 'CLtot+=-*[0-9]*\.*[0-9]*', 'match');
        
        % Remove the Alpha= string
        cel = strrep(cel, 'CLtot=', '');
        
        % Convert the string value into a numeric value and store
        % this in a variable called value
        CL = str2double(cel);
        % Get out of the loop
        break;
    end
end
% Close the file
fclose(f);
%% clean AVL directory
delete([AVLDir obj.Data.FileId '*.dat']);
delete([AVLDir obj.Data.FileId '*.avl']);
delete([AVLDir obj.Data.FileId '*.key']);
if ismac
    warning off;
    delete([AVLDir obj.Data.FileId 'fort.6']);
    warning on;
end
end
