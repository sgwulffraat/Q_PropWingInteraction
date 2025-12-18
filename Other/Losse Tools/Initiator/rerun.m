function [C] = rerun(fileName,module)
%Restores the Aircraft XML file as input and runs Initiator module
%Input: rerun(filename,module)

%Example: rerun('G650','GeometryEstimation')

% Add directories to file path
listing = dir;
slash = filesep;
for i = 1:length(listing)
    % Check if it's a dir and if it's not a hidden directory (ex: .svn)
    currentItem = [pwd slash listing(i).name];
    if isdir(currentItem) && isempty(regexp(currentItem,'\\\.', 'once'))
        addpath(genpath(fullfile(currentItem)));
    end
    % Remove Plots directory from path
end

fileDir = 'CleanInputFiles';

OriginalList = dir(fileDir);
for i = 3:length(OriginalList)
    [~,check1,~] = fileparts(OriginalList(i).name);
    if strcmp(check1,fileName) || strcmpi(check1,['settings_' fileName]);
        copyfile([fileDir filesep OriginalList(i).name],'.');
    end
end

close all

C = InitiatorController([fileName '.xml']);
% C.FiguresVisible = false;

C.runModule(module)

end
