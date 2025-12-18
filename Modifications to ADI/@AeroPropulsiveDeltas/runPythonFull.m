%% Runs the python script 'runme' and returns the wingsys


function runPythonFull(self)
    design_name = "Temp/Temp_design.mat";
    AVL = self.Controller.getModuleResults('AVLVLM').DesignCruise;
    visc = false;
    skinf = false;
    iter_max = 3;
   
    engines = self.Aircraft.findPart('Engine');
    if length(engines)== 2
        loc = engines{1}.LocationFracs(2); % spanwise location fraction
        if abs(loc)>0.99
            props =  {'wt'}; 
        else
             props =  {'ib'};
        end
        
        
    elseif length(engines)== 4
        props = {'ib', 'wt'};
    end


    cd ..;
    cd Aero;       % go to folder where aero tool is stored
    %Clear loaded python modules and load the runme file
    clear mod
    mod = py.importlib.import_module('runme');     % import python script to be ran
    py.importlib.reload(mod); 

    %Map to python 
    props = py.list(props);
    visc = py.bool(visc);
    skinf = py.bool(skinf);
    iter_max = py.int(iter_max);

    %% Run 
    alpha = AVL.Cruise.Alpha +1.5; %same alpha as avl + incidence
    r = mod.main(design_name, alpha, visc,skinf, iter_max, props);
    
    cd ..;
    cd Initiator;
    
    %% Collect results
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
    self.Results.full.Stripdata= cell2table(strip_, 'VariableNames', keys_);
    self.Results.full.Stripdata.C4 = [];
    self.Results.full.Stripdata.cdp = [];
    self.Results.full.Stripdata.LE = [];
    self.Results.full.Stripdata.x_coord = [];

    %Get relevant results
    self.Results.full.CL_wing = res.vlm.res{'CL'};
    self.Results.full.CD_wing = res.vlm.res{'CD'};
    self.Results.full.CDp_wing = res.vlm.res{'CDp'};
    self.Results.full.CDi_wing = res.vlm.res{'CDi'};
    self.Results.alpha = res.vlm.res{'alpha'};
    self.Results.rho = res.vlm.res{'rho'};
    self.Results.S = res.vlm.res{'S'};
    self.Results.Vinf = res.vlm.res{'Vinf'};

    self.Results.full.L_wing = res.vlm.res{'L'};
    self.Results.full.D_wing = res.vlm.res{'D'};
    self.Results.full.M_wing = res.vlm.res{'M'};
    
    T_ = cell(T);
    if length(res.propellers) > 0
        self.Results.T1 = T_{1} ;
    end
    
    if length(res.propellers) > 1
        self.Results.T2 = T_{2} ;
    end

%   %% Scale strip results such that CL_wing = AVL.CL_wing
%       % Scale wing strip data
%     %wingsys = wingsys_; 
%     CL_wing_req = AVL.CLPullup.Surfaces.MainWing.CL*2;
%     CL_ac_req = AVL.CLPullup.CL;
%     self.Results.scaled.Stripdata = table();
%     self.Results.scaled.Stripdata.y = self.Results.unscaled.Stripdata.y;
%     self.Results.scaled.Stripdata.chord = self.Results.unscaled.Stripdata.chord;
%     self.Results.scaled.Stripdata.area = self.Results.unscaled.Stripdata.area;
%     self.Results.scaled.Stripdata.cl = self.Results.unscaled.Stripdata.cl/self.Results.unscaled.CL_wing*CL_wing_req;
%     self.Results.scaled.Stripdata.cm = self.Results.unscaled.Stripdata.cm/self.Results.unscaled.CL_wing*CL_wing_req;
%     self.Results.scaled.Stripdata.cd = self.Results.unscaled.Stripdata.cd/self.Results.unscaled.CL_wing*CL_wing_req;
%     self.Results.scaled.CL_wing = CL_wing_req;   
%     self.Results.scaled.CL = CL_ac_req; %CL of complete aircraft
%     
end





