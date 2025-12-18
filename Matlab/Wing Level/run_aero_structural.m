
function [design] =  run_aero_structural(file_name, props, mod)
    %file_name: name of design input file eg  'TP_tip_high_02_kink0_ATRairfoil'; 
    %props: propellers to be taken into account in aerodynamic module eg {} or {'ib', 'wt'}
    %mod: indicates if design is modified design  true for modified design, false if original

    % returns design structure compromising geometry of wing and
    % propellers, wing mass, aerodyanmic strip results and propeller thrust
    
    addpath('../../Data/Design/Modified');
    addpath('../../Data/Temp');

    % load design
    name = file_name;    % name of controller file with design
    C = sprintf('%s.mat', name);
    C = load(C);
    
    splt = split(name, '/');
    design.name = string(join(splt(end-2:end), '/'));

    % Collect information about design
    design.modified = mod;
    design.ib.location = C.obj.Aircraft.Parts.Engine1.Position - C.obj.Aircraft.Parts.MainWing.Position;
    design.ib.diameter = C.obj.Aircraft.Parts.Engine1.FanDiameter;
    design.wt.location = C.obj.Aircraft.Parts.Engine4.Position - C.obj.Aircraft.Parts.MainWing.Position;
    design.wt.diameter = C.obj.Aircraft.Parts.Engine4.FanDiameter;
    design.wing.span = C.obj.Aircraft.Parts.MainWing.Span;
    design.wing.area = C.obj.Aircraft.Parts.MainWing.Area;
    design.wing.root_chord = C.obj.Aircraft.Parts.MainWing.RootChord;
    design.wing.tip_chord = C.obj.Aircraft.Parts.MainWing.RootChord * C.obj.Aircraft.Parts.MainWing.Tapers;

    pullup.CL.aircraft = C.obj.Results.AVLVLM.DesignCruise.CLPullup.CL;
    pullup.CD.aircraft = C.obj.Results.AVLVLM.DesignCruise.CLPullup.CD;
    pullup.CL.wing = C.obj.Results.AVLVLM.DesignCruise.CLPullup.Surfaces.MainWing.CL*2;
    pullup.CD.wing = C.obj.Results.AVLVLM.DesignCruise.CLPullup.Surfaces.MainWing.CD;
    pullup.CL.tail = C.obj.Results.AVLVLM.DesignCruise.CLPullup.Surfaces.HorizontalStabiliser.CL*2;
    pullup.CD.tail = C.obj.Results.AVLVLM.DesignCruise.CLPullup.Surfaces.HorizontalStabiliser.CD;
    pullup.alpha = C.obj.Results.AVLVLM.DesignCruise.CLPullup.Alpha;
    ind = mean(C.obj.Aircraft.Parts.MainWing.Twists);   % incidence angle

    % Run Aero module in python if required
    save_name = sprintf('../../Data/Results/%s_.mat', design.name);
    if isfile(save_name)
        warning('off','all')
        S = load(save_name);
        warning('on','all')
        wingsys = S.data.aeroResults;     
    else
    
        alpha = pullup.alpha;   %+ ind ;%8+1.5;              % angle of attack + twist (=1.5)
        iter_max = 4;           % maximum number of iterations
        visc = false;           % viscous run boolean
        skinf = false;          % skin friction boolean

        wingsys = run_python(design.name, alpha, visc,skinf, iter_max,props ); 
    end
    % Scale wing strip data
    %wingsys = wingsys_; 
    wingsys_.table = table();
    wingsys_.table.y = wingsys.table.y;
    wingsys_.table.chord = wingsys.table.chord;
    wingsys_.table.area = wingsys.table.area;
    wingsys_.table.cl = wingsys.table.cl/wingsys.CL_wing*pullup.CL.wing;
    wingsys_.table.cm = wingsys.table.cm/wingsys.CL_wing*pullup.CL.wing;
    wingsys_.table.cd = wingsys.table.cd/wingsys.CL_wing*pullup.CL.wing;
    wingsys_.CL = pullup.CL.aircraft;   %CL of complete aircraft
    wingsys_.S = wingsys.S; 
    wingsys_.Vinf = wingsys.Vinf; 
    wingsys_.rho = wingsys.rho; 
    wingsys_.alpha = wingsys.alpha; 


    
    % Temporary save scaled wingsys strip results to Temp directory such that it can be used by the FEM                                                                                                       -
    splt = split(design.name, '/');
    jn = string(join(splt(end), '/'));
    name = sprintf('../../Data/Temp/%s_wingsys.mat', jn);
    save(name, 'wingsys_') 
    % Run FEM wing weight estimation
    res = run_FEM(design.name, 'full'); % true for avl data usage
    delete(name)
    
    mass_ = res.Results.MainWing.Mass;
    
    % get data if avl data is used 
    design.wingMass = mass_ ;
    if mod == false
        design.avl.wingMass = C.obj.Results.FemWingWeight.MainWing.Mass;    % wingmass as obtained from initiator (only valid if design unmodified)
        design.avl.strip = C.obj.Results.AVLVLM.DesignCruise.CLPullup.Surfaces.MainWing;
    else
        design.avl.strip = C.obj.Results.AVLVLM.DesignCruise.CLPullup.Surfaces.MainWing;
        res_o = run_FEM(design.name, 'avl'); % use avl results
        design.avl.wingMass = res_o.Results.MainWing.Mass;
    end
    
  
    res_clean = run_FEM(design.name, 'clean'); % use clean wing results
    design.clean.strip = res_clean.pullupResults.table;
    design.clean.wingMass = res_clean.Results.MainWing.Mass;

    
    design.aeroResults = wingsys;  %Results obtained from aero tool
    design.aeroResults.table_scaled = wingsys_.table;
    design.aeroResults.CL_wing_req = pullup.CL.wing;
end    

    % plot(wingsys.table.y, wingsys.table.cl./max(wingsys.table.cl))
    % hold on
%     MainWing = C.obj.Results.AVLVLM.DesignCruise.CLPullup.Surfaces.MainWing;
%     plot(MainWing.Y, MainWing.Cl)
%     hold on
%     plot(wingsys1.table.y, wingsys1.table.cl/wingsys1.CL_wing*MainWing.CL*2)
%     legend('AVL', 'AeroTool')
%     legend('Location','northwest')
%     xlabel('y [m]')
%     ylabel('Cl [-]')

    % figure()
    % plot(MainWing.Y, MainWing.Cm)
    % hold on
    % plot(wingsys1.table.y, wingsys1.table.cm)
    % legend('AVL', 'AeroTool')
    % legend('Location','northwest')
    % xlabel('y [m]')
    % ylabel('Cm [-]')

    %plot(wingsys1.table.y, wingsys1.table.cl)
    % plot(wingsys2.table.y, wingsys2.table.cl)
    % plot(wingsys3.table.y, wingsys3.table.cl)
    % plot(wingsys4.table.y, wingsys4.table.cl)
    
  % Store:
  % - 

