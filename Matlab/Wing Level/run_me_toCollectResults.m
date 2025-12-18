clear all
baseline = "TP_tip_high_01_kink0_ATRairfoil"; %name of baseline design

dr = sprintf('../../Data/Results/%s/', baseline);
folders = dir(dr);
folders_ = folders(~ismember({folders(:).name},{'.','..'}));
folders_ = folders_([folders_(:).isdir]);

results_table = table();
k=0;

for i = 1:length(folders_)
    folder = folders_(i).name;
    f = sprintf('%s/%s', dr, folder);
    files = dir(f);
    files_  = files(~[files(:).isdir]) ;
    files_ = extractfield(files_,'name');

    % for all designs
    for file = files_
        k=k+1;
        full_name = string(file);
        if contains(full_name, 'mod')
            mod = true;
        else
            mod = false;
        end
        % get design settings used
        splt = split(full_name, '_');
        CD = double(splt(end-1));
        yb = double(splt(end-2));
        A_ratio = double(splt(end-3));
        phi = double(splt(end-4));
        
        % load results
        warning('off','all')
        res = load( sprintf('%s%s/%s', dr, folder,full_name));
        warning('on','all')
        data = res.data;
        clean_mass = data.clean.wingMass;
        avl_mass = data.avl.wingMass;
        aero_mass = data.wingMass;
        strip = k;
        strip_ = data.aeroResults.table_scaled;
        strip_data_name = sprintf('../../Data/Results/%s/Strip_idx_%i.dat',baseline,k);
        writetable(strip_,strip_data_name) 
        
        %load obj
        obj = load(sprintf('../../Data/Design/Modified/%s/%s/%s',baseline, folder,strrep(full_name,'_.', '.')));
        Class2 = obj.obj.getModuleResults('Class2WeightEstimation');
        Engines = obj.obj.Aircraft.findPart('Engine');
        Class2Handle = obj.obj.getModuleHandle('Class2WeightEstimation');
        
        for j = 1:length(Engines)
            total = Class2Handle.sumStruct(Class2.Parts.(removeSpaces(Engines{j}.Name)));
            propMass(j) = total.Mass;
        end
        ElectricPropulsionSystemMass = sum(propMass(1:2));
        NonElectricPropulsionSystemMass = sum(propMass(3:4));
        PropulsionSystemMass = sum(propMass);
        CableMass = Class2.Parts.hybridElectWingCable.Mass;
        
        
        %store in table
        row = {mod, phi,A_ratio, yb, CD, aero_mass, clean_mass, avl_mass...
          ,folder, strip, PropulsionSystemMass, NonElectricPropulsionSystemMass, ElectricPropulsionSystemMass, CableMass };
        results_table = [results_table; cell2table(row)];
    end
end
%Set variable names
results_table.Properties.VariableNames = {'Modified', 'phi', 'Area_ratio'... 
    'IBP_location' 'Assumed_CD' 'Wingmass_Aero' 'Wingmass_clean' ...
    'Wingmass_avl' 'Sweep' 'Strip_data_idx' 'PropulsionSystemMass' ...
    'NonElectricPropulsionSystemMass' 'ElectricPropulsionSystemMass' 'CableMass'};

fl_name = sprintf('../../Data/Results/%s/Results.dat', baseline);
writetable(results_table,fl_name) 
