function restore_old(varargin)
%RESTORE Restores XML files from CleanInputFiles

XML_DIR = 'OldInputFiles';

addpath(genpath(fullfile('Tools','TIXI')));

if nargin > 0
    inputFiles = cellfun(@(n) fullfile(XML_DIR,[n '.xml']),...
        varargin,'UniformOutput', false);
    if ~all(cellfun(@(f) exist(f,'file'), inputFiles))
        error('Invalid argument, file does not exist.');
    end
    nFiles = length(inputFiles);
    settingFiles = cell(1,nFiles);
    for idx = 1:nFiles
       h = tixiOpenDocument(inputFiles{idx});
       fileName = tixiGetTextAttribute(h,'//settings','source');
       settingFiles{idx} = fullfile(XML_DIR,fileName);
       tixiCloseDocument(h);
    end
    fileList = [inputFiles settingFiles];
else
    listing = dir(XML_DIR);
    files = listing(~[listing.isdir]);
    fileList = cellfun(@(n) fullfile(XML_DIR,n),...
        {files.name}, 'UniformOutput', false);
end

for idx = 1:length(fileList)
    [~,~,ext] = fileparts(fileList{idx});
    if strcmp(ext,'.xml')
        copyfile(fileList{idx},'.');
    end
end

end
