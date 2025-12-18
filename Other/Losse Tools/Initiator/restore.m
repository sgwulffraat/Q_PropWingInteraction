function restore(varargin)
%RESTORE Restores XML files from CleanInputFiles

XML_DIR = 'InputFiles';

addpath(genpath(fullfile('Tools','TIXI')));

if nargin > 0
    fileList = cellfun(@(n) fullfile(XML_DIR,[n '.xml']),...
        varargin,'UniformOutput', false);
    if ~all(cellfun(@(f) exist(f,'file'), fileList))
        error('Invalid argument, file does not exist.');
    end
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
