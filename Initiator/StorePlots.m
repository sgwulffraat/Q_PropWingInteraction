function StorePlots(folder)
%% Function Description 
% This function is used to automatically save the relevant images in the
% requested 'folder'.

% NOTE that this function will save each figure in the
% formats (.fig/.eps/.png/.tikz). This will take a long time, so be sure of
% which figures you want to be saved!

% Made by: Jelle Boersma (2016)

%% Relevant Figures

% These are the figure numbers in which you are interested
figs = [1 2 10 81 82 83 84 11 55 15 23 21 42 41 4 6 3 92 93];

%% Make Folder
% Check if the figure folder already exists. If not, it is generated.
if ~exist(folder)
    mkdir(folder);
end

%% Loop Over all Figures

% Add all code functions of the Tikz folder to the search path
addpath(genpath('./Tools/Tikz/'))

% List of all open figures
base = get(0,'Children');

for i = 1:length(base)
    handle = base(i);
    if ismember(handle.Number,figs)
        % Fig file
        savefig(handle, strcat([folder,'/',handle.Name,'.fig'])); 
        % PNG file
        saveas(handle, strcat([folder,'/',handle.Name,'.png'])); 
        % EPS file
        saveas(handle,strcat([folder,'/',handle.Name,'.eps']), 'epsc');
        % Tikz File
        matlab2tikz(strcat([folder,'/',handle.Name,'.tikz']), 'showInfo', false);
    end
end

    
end

