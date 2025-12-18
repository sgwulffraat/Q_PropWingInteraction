%% Runs the python script 'runme' and returns the wingsys


function wingsys = run_python(design, alpha, visc,skinf, iter_max, props)
    cd ..;
    cd ..;
    cd Aero;       % go to folder where aero tool is stored
    %Clear loaded python modules and load the runme file
    clear mod
    mod = py.importlib.import_module('runme');     % import python script to be ran

    %Settings for the run. mapping data type from matlab to python
%     props = py.list();      % propellers to be taken into account
%     alpha = -3.566+1.5;              % angle of attack +twist (=1.5)
%     iter_max = 1;           % maximum number of iterations
%     visc = py.bool(false);  % viscous run boolean

    %Map to python 
    props = py.list(props);
    visc = py.bool(visc);
    skinf = py.bool(skinf);
    iter_max = py.int(iter_max);

    %Run 
    design_name = sprintf('Design/Modified/%s_.mat', design);
    r = mod.main(string(design_name), alpha, visc,skinf, iter_max, props);
    
    res = r{1};
    T = r{2};


    %Procces strip results from python data frame to matlab table
    strip = res.vlm.Strip;
    index = strip.index;
    i = index.tolist();

    strip_ = {};
    strip_(:,1) = cell(i)';
    values = strip.values;
    val = values.tolist();

    keys = cell(strip.keys.tolist());

    for i =1:length(val)
        v = val{i};
        strip_(i,2:length(v)+1) = cell(v);
    end


    keys_ ={};
    keys_{1} = 'y';
    for j = 1:length(keys)
        key = string(keys(j));
        keys_{j+1} = char(key);
    end

    %Create table
    wingsys.table= cell2table(strip_, 'VariableNames', keys_);
    wingsys.table.C4 = [];
    wingsys.table.cdp = [];
    wingsys.table.LE = [];
    wingsys.table.x_coord = [];

    %Get relevant results
    wingsys.CL_wing = res.vlm.res{'CL'};
    wingsys.CD_wing = res.vlm.res{'CD'};
    wingsys.CDp_wing = res.vlm.res{'CDp'};
    wingsys.CDi_wing = res.vlm.res{'CDi'};
    wingsys.alpha = res.vlm.res{'alpha'};
    wingsys.rho = res.vlm.res{'rho'};
    wingsys.S = res.vlm.res{'S'};
    wingsys.Vinf = res.vlm.res{'Vinf'};

    wingsys.L_wing = res.vlm.res{'L'};
    wingsys.D_wing = res.vlm.res{'D'};
    wingsys.M_wing = res.vlm.res{'M'};
    
    T_ = cell(T);
    if length(res.propellers) > 0
        wingsys.T1 = T_{1} ;
    end
    
    if length(res.propellers) > 1
        wingsys.T2 = T_{2} ;
    end
    
    cd ..;
    cd Matlab;
    cd 'Wing Level';
end








