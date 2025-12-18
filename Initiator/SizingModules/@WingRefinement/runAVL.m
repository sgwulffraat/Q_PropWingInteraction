function AVL = runAVL(obj,Wing,CL,Mach)
%% Input data

Cref = Wing.meanAeroChord;
Bref = Wing.Span;
Sref = obj.Aircraft.Reference.Area;
Twists = Wing.Twists;
Chords = Wing.getChords;
N = length(Wing.Sections);
[X,Y,Z] = Wing.outerPoints; % Global frame
[X,Y,Z] = Wing.translate(X,Y,Z,-Wing.Position); % Local wing frame
X = X(1,:); Y = Y(1,:); Z = Z(1,:); % Leading edge only

% AVL discretization
Nchordwise = 20;
Cspace = 1.0;
Nspanwise = 20;
Sspace = 1.0;


%% Directory handling

%fileID to prevent using old files (already present)
fileID = randstr(5);

%filenames
airfoilFilename = @(i) [fileID '_Airfoil_' num2str(i) '.dat'];
geometryFilename = strcat(fileID,'_Geometry.avl');
inputFilename = strcat(fileID,'_Input.dat');
forcesFilename = strcat(fileID,'_Forces.dat');
stripFilename = strcat(fileID,'_StripData.dat');

% AVL Directory
cd(['.' filesep 'External' filesep 'AVL' filesep]);

%% Write start and outboard airfoils
% print (x,y) coordinates

for i = 1:N
    Data = Wing.Sections(i).SourceData;
    name = airfoilFilename(i);
    fid = fopen(name,'wt');
    for j=1:length(Data)
        fprintf(fid, '%f %f\n', Data(j,1), Data(j,2));
    end
    fclose(fid);
end


%% Write .avl geometry file

%open file (create)
fid = fopen(geometryFilename,'wt');
fprintf(fid, 'Wing\n');%case title

%specify mach number
fprintf(fid, '#mach\n');
fprintf(fid, '%.2f\n',Mach);

%set symmetry
fprintf(fid, '#iYsym	iZsym	Zsym\n0	0	0	\n');

%define planform size
fprintf(fid, '#Sref	Cref    Bref\n%.2f %.2f %.2f\n',Sref,Cref,Bref);
fprintf(fid, '#Xref	Yref	Zref\n0.0 0.0 0.0\n');
fprintf(fid, '#===========================================\n');

%create wing
fprintf(fid, 'SURFACE\nWing\n\n');

%define grid spacing
fprintf(fid, '#Nchordwise  Cspace   Nspanwise   Sspace\n');
fprintf(fid, '%i %.2f %i %.2f\n\n', Nchordwise, Cspace, Nspanwise, Sspace);

%create duplicate wing in y-direction
fprintf(fid, 'YDUPLICATE\n0.0\n\n');
fprintf(fid, '#-------------------------------------------\n\n');

% Write sections
for i = 1:N;
    fprintf(fid, 'SECTION\n');
    fprintf(fid, '#Xle    Yle    Zle     Chord   Ainc  [Nspanwise  Sspace]\n');
    fprintf(fid, '%.2f %.2f %.2f %.2f %.2f\n\n', X(i), Y(i), Z(i), Chords(i), Twists(i));
    fprintf(fid, 'AFIL\n');
    fprintf(fid, '%s \n',airfoilFilename(i));
    fprintf(fid, '\n');
end
fclose(fid); %close file


%% Write input file

fid2 = fopen(inputFilename,'wt');
    fprintf(fid2, 'load %s\n',geometryFilename);        %load geometry file
    fprintf(fid2, 'oper\n');                            %go to oper mode
    fprintf(fid2, 'm\nmn %.2f\n\n', Mach);              %specify mach number
    %fprintf(fid2, 'a\na %.2f\n', alpha_deg);            %specify alpha
    fprintf(fid2, 'a\nc %.2f\n', CL);                   %specify wing CL
    fprintf(fid2, 'x\n');                               %execute
    fprintf(fid2, strcat('ft\n',forcesFilename,'\n'));  %store total forces
    fprintf(fid2, strcat('fs\n',stripFilename,'\n'));   %store strip forces
    fprintf(fid2, '\nquit\n');                          %quit AVL
fclose(fid2);

%% Run AVL

[~,~] = jsystem(['avl.exe < ' inputFilename]); %run executable with content of fname as inputs

%% Collect data

%try-catch system for deleting input files if AVL fails to produce output
%the whole module will still crash, but at least it does not leave files
try
    fid3 = fopen(forcesFilename,'r'); %open forces file
    while true
        line = fgets(fid3);
        if strfind(line,'Alpha')
            AVL.Alpha = str2double(line(13:20));
        elseif strfind(line,'CLtot')
            AVL.CL = str2double(line(13:20));
        elseif strfind(line,'CDtot')
            AVL.CD = str2double(line(13:20));
        elseif strfind(line,' e = ')
            AVL.eff = str2double(line(36:41));
            break
        end
    end
    fclose(fid3);
    
    fid4 = fopen(stripFilename,'r');%open strip data file
    for count2 = 1:20;%skip first 24 lines
        fgets(fid4);
    end
    A = [13,Nchordwise];%store strip data
    stripData = transpose(fscanf(fid4, '%i %f %f %f %f %f %f %f %f %f %f %f %f', A));
    fclose(fid4);
catch
    %give error message and delete files
    obj.showMessage('Error while running AVL for wing root design.');
    delete(geometryFilename,inputFilename);
    for i = 1:N
        delete(airfoilFilename(i));
    end
end

% Delete files
delete(geometryFilename,inputFilename,forcesFilename,stripFilename);
for i = 1:N
    delete(airfoilFilename(i));
end

%% extract spanwise data from matrix
% columns contain:
% #, Yle, Chord, Area, c*cl, ai, cl_norm, cl, cd, cdv, cm_c/4, cm_LE, C.P.x/c.
AVL.y = stripData(:,2);
AVL.chord = stripData(:,3);
AVL.area = stripData(:,4);
AVL.cl_c = stripData(:,5);
AVL.ai = stripData(:,6);
AVL.clnorm = stripData(:,7);
AVL.cl = stripData(:,8);
AVL.cd = stripData(:,9);
AVL.cdv = stripData(:,10);
AVL.cm_qc = stripData(:,11);
AVL.cm_le = stripData(:,12);
AVL.cp = stripData(:,13);

% move back to main dir
cd(['..' filesep '..']);

end

% Marten Sol (2015)
% Revised by J.Y. Boersma