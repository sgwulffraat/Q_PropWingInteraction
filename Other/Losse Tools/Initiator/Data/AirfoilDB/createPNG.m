% Script to read airfoil .dat files and reorders data

%% Get file names
list = ls('*.dat');
filenames = cell(size(list,1),1);
for i = 1:size(list,1)
    filenames{i} = strrep(list(i,:),' ',''); % spaces removed!
end

%% Loop through files and create a png plot
for i = 1:length(filenames)
    file = filenames{i}
    [pathstr,name,ext] = fileparts(file);
try
    import = importdata(file);
    if isstruct(import)
        data = import.data;
    else
        data = import;
    end
    
catch exception
    if strcmpi(exception.identifier,'MATLAB:importdata:FileNotFound')
        error(['Airfoil data file "', file '" is not in ' datDir]);
    else
        rethrow(exception)
    end
end

%% MODIFICATIONS 1-10-2015 Malcom Brown

% Remove big numbers not part of airfoil (most of the time this is header
% info) and NaNs
data(any(data > 10,2),:) = [];
data(:,any(data > 10,1)) = [];
data(all(isnan(data),2),:) = [];
data(:,all(isnan(data),1)) = [];

scale = 1/max(data(:,1));
data = scale.*data;

%% Reorder data if nessecary to TE -> LE -> TE
% See if nose is first, if so, reverse the first part
if find(data(:,1) == min(data(:,1)),1) == 1
    noseIndex = find(data(:,1) == max(data(:,1)),1);
    data(1:noseIndex,:) = flipud(data(1:noseIndex,:));
end

% If nose is not first in second half of the list, reverse
noseIndex = find(data(:,1) == min(data(:,1)),1);
if noseIndex == 1
    data(noseIndex+1:end,:) = flipud(data(noseIndex+1:end,:));
end

fig = figure;
plot(data(:,1),data(:,2),'-o')
title(filenames{i})
axis equal
figure
saveas(fig,name,'png')

% button = questdlg('delete?','airfoils','No');
% 
% if strcmp(button,'Yes')
%     delete(file)
% elseif strcmp(button,'Cancel')
%     keyboard
% end

end


