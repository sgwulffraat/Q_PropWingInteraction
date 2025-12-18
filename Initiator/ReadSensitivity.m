% Load sensitivity study
clear
clc

% Aircraft
% AC = {};% 'Falcon20' ,
AC = {'Learjet45','G650','Phenom300','Falcon7X','Citation-II'}; %'A320-200','B767-300ER','F100'
names = {'nac','emp','wing','all'};
fields = {'MTOM','OEM','FF','FM_harm','FM_max','LDmax','CD0'};
TLR = {'Pax','Range','Mach','Altitude','SFC','AspectRatio'};
fieldnames = {'MTOM','OEM','Fuel fraction','Harmonic fuel','Maximum fuel','$(L/D)_{max}$','$C_{D_0}$'};
units = {'[kg]','[kg]','','[kg]','[kg]','',''};
precision = [0 0 3 0 0 2 4]; % number of decimals per field

% Fields (Each row is an aircraft, each column a laminar variation)
for j = 1:length(fields)
    D.(fields{j}) = zeros(length(AC),1+2*length(names)); 
end

% Loop over aircraft
for i = 1:length(AC)
    ac = AC{i};
    folder = ['./SensitivyResults/' ac '/'];
    
    % Load turbulent reference
    load([folder ac '_turb.mat'],'Data');
    Data.CD0details = Data.CD0;
    Data.CD0 = Data.CD0.Total;
    
    % Write to fields
    for j = 1:length(fields)
        D.(fields{j})(i,1) = Data.(fields{j});
    end
    % Write the TLR to fields (=constant per level of laminar flow)
    for j = 1:length(TLR)
        D.(TLR{j})(i) = Data.(TLR{j});
    end

    % Loop over laminar variations
    for j = 1:length(names)
        % Load laminar results
        load([folder ac '_lam_' names{j} '.mat'],'Data');
        Data.CD0details = Data.CD0;
        Data.CD0 = Data.CD0.Total;
        
        % Write to fields
        for k = 1:length(fields)
            value = Data.(fields{k});
            D.(fields{k})(i,j*2) = value;
            D.(fields{k})(i,j*2+1) = ((value-D.(fields{k})(i,1)) / D.(fields{k})(i,1))*100;
        end
        
    end
    
end

%% Table per aircraft

% fid = fopen('LatexTables.txt','w');
% for i = 1:length(AC)
%     fprintf(fid,'%s\n',AC{i});
%     for j = 1:length(fields)
%         fprintf(fid,['%s %s & %.' num2str(precision(j)) 'f'],fieldnames{j}, units{j}, D.(fields{j})(i,1));
%         fprintf(fid,[' & %.' num2str(precision(j)) 'f (%.1f\\%%)'], D.(fields{j})(i,2:end) );
%         fprintf(fid,' \\\\ \n');
%     end
%     fprintf(fid,'\n\n');
% end
% fclose(fid);

%% Averages and standard deviations

cols = (1:length(names))*2+1;
fid = fopen('LatexAverages.txt','w');
for j = 1:length(fields)
    dat = D.(fields{j});
    fprintf(fid,'%s',fieldnames{j});
    fprintf(fid,' & %.1f\\%% (%.2f)', [mean(dat(:,cols)); std(dat(:,cols))] );
    fprintf(fid,' \\\\ \n');
end
fclose(fid);


