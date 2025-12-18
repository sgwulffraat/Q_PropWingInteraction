clear classes 
props = {'ib', 'wt'};
%file = 'TP_tip_high_02_kink0_ATRairfoil__0.200_0.8735_0.030';

%addpath('../Data/Design/Modified');
addpath('../../Data/Design');
baseline = 'TP_tip_high_03_kink0_ATRairfoil';

dr = sprintf('../../Data/Design/Modified/%s', baseline);
folders = dir(dr);
folders_ = folders(~ismember({folders(:).name},{'.','..'}));

for i = 1:length(folders_) %%%%%%%%%%%%%%%%%
% for i = 1
    folder = folders_(i).name;
 %   folder='Aphi03';
    %folder = 'phi_A';
    f = sprintf('%s/%s', dr, folder);
    files = dir(f);
    files_  = files(~[files(:).isdir]) ;
    files_ = extractfield(files_,'name');

    for file = files_
        full_name = string(file);
        if contains(full_name, '_.mat')
            name = erase(full_name, '_.mat');
            name_ = sprintf('%s/%s', f, name);
            mod = contains(full_name, 'mod'); % if 'mod' in file name design is modified
            data =  run_aero_structural(name_, props, mod);   


            %save results
            fldr = sprintf('../../Data/Results/%s/%s/', baseline,folder);

            % create directory if not exists       
            if ~exist(fldr, 'dir')
                mkdir(fldr)
            end

            save_name = sprintf('%s/%s', fldr, full_name);
            save(save_name,'data');
        end
    end
end





