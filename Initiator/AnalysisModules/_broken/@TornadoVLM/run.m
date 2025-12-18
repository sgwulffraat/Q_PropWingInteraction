function run(obj)
%RUN Run method of the TornadoVLM module

%% Input

% Tornado option
aero.AnalysisType       = obj.Controller.getSetting('TornadoAnalysisType');


% Compressibility correction
aero.CC                 = obj.Controller.getSetting('TornadoCompressibilityCorrection');


% Compressibility Correction override - Empirical method (#2) is only available for Conventional, Canard and ThreeSurface
if aero.CC == 2 && ~strcmp(obj.Aircraft.Type,'Conventional') && ~strcmp(obj.Aircraft.Type,'Canard') && ~strcmp(obj.Aircraft.Type,'ThreeSurface')
    aero.CC             = 1;
    obj.showMessage('Empirical compressibility correction not available for this aircraft type.')
    obj.showMessage('Reset to Default: Prandtl-Glauert transformation')
end



% Relaxed Wake
aero.wake.relaxed       = obj.Controller.getSetting('TornadoWakeRelaxed');
aero.wake.growthrate    = obj.Controller.getSetting('TornadoWakeGrowthRate');
aero.wake.length        = obj.Controller.getSetting('TornadoWakeLength');
aero.wake.elemlength    = obj.Controller.getSetting('TornadoWakeElementLength');
aero.wake.loops         = obj.Controller.getSetting('TornadoWakeLoops');

% Flight state
aero.alpha              = obj.Controller.getSetting('TornadoAngleOfAttackMultiple');
aero.alpha_fd           = obj.Controller.getSetting('TornadoAngleOfAttackSingle');
aero.beta               = obj.Controller.getSetting('TornadoSideSlip');
aero.mach               = obj.Aircraft.Requirements.CruiseMach;
aero.alt                = obj.Aircraft.Requirements.Altitude;
aero.P                  = obj.Controller.getSetting('TornadoRollRate');
aero.Q                  = obj.Controller.getSetting('TornadoPitchRate');
aero.R                  = obj.Controller.getSetting('TornadoYawRate');


% VERIFY - update met CD0
% dragResults = obj.Controller.getModuleResults('EmpiricalDragEstimation');
% aero.cd0    = dragResults.CruiseCDp;           % Total configuration zero-lift drag coefficient
aero.cd0 = 0;

%% Default input values

% aero.AnalysisType       = 'Tornado_fd'                                    % Option for Tornado analysis: 'Tornado' = 3-point angle of attack analysis, 'Tornado_fd' = 1-point angle of attack with finite difference.
%
% aero.CC                 = 1;                                              % Compressibility correction: 1 = Prandtl-Glauert Transformation (beta-method, for all aircraft), 2 = Empirical correction (kappa-r-method, for conventional/canard/threesurface)
%
% aero.wake.relaxed       = 0;                                              % Boolean for relaxed wake: 0 = off, 1 = on
% aero.wake.growthrate    = 1.3;                                            % Wake element growth rate: multiplier value that defines cell growth rate, must be larger than 1.
% aero.wake.length        = 1.5;                                            % Relaxed wake length, expressed in terms of reference wing spans (b)
% aero.wake.elemlength    = 0.1;                                            % Relaxed wake element length, size of wake elements, expressed as a fraction of total (0.1 = 10% of length, corresponding to at least 10 wake cells)
% aero.wake.loops         = 1;                                              % Number of feedback loops from wake relaxation on circulation calculation.







%% Analysis Functions

geo = obj.torn_Geo;                                                              % Retrieves and writes aircraft geometric parameters for Tornado

obj.calc_aero(aero,geo);                                                        % Calculates all the aerodynamic properties using Tornado











%% Stability analysis - Post-processing
%

class2Results = obj.Controller.getModuleResults('Class2WeightEstimation');
CG      = class2Results.MTOMMission.CG;
X_cg    = CG(1);


% Longitudinal stability (C_m_alpha)
% Re-calculates pCM for new CG position (Tornado assumes X_cg = 0) and finds Static Margin

MAC = obj.Aircraft.Reference.Chord;

if strcmp(aero.AnalysisType,'Tornado_fd') || strcmp(aero.AnalysisType,'All')
    
    pCL         = obj.Aero.Tornado_fd.CL;
    pCM         = obj.Aero.Tornado_fd.CM;
    X_np        = obj.Aero.Tornado_fd.NP(1);
    
    pCM(1)      = pCM(1) + pCL(1) * X_cg / MAC;
    SM          = ( X_np - X_cg ) / MAC * 100;
    
    % Save to specific results
    obj.Aero.Tornado_fd.CM 	= pCM;                                          % New moment polar
    obj.Aero.Tornado_fd.SM 	= SM;                                           % Static margin
    
    % Save to global results
    obj.Results.CM          = pCM;
    obj.Results.SM          = [X_np 0 0];
    
end
if strcmp(aero.AnalysisType,'Tornado') || strcmp(aero.AnalysisType,'All')
    
    pCL         = obj.Aero.Tornado.CL;
    pCM         = obj.Aero.Tornado.CM;
    X_np        = obj.Aero.Tornado.NP(1);
    
    pCM(1)      = pCM(1) + pCL(1) * X_cg / MAC;
    SM          = ( X_np - X_cg ) / MAC * 100;
    
    obj.Aero.Tornado.CM  	= pCM;
    obj.Aero.Tornado.SM  	= SM;
    
    obj.Results.CM          = pCM;
    obj.Results.SM          = [X_np 0 0];
end



% Only for quasi-conventional
if aero.CC == 2
    % Lateral stability (C_n_beta, C_l_beta, for semi-conventional aircraft only (conventional, canard, threesurface)
    obj.calc_aero_empirical('Stability',0,aero.mach,aero,CG);
end









%% Wake plot

no = 1;

% Load data
lattice         = obj.Aero.Tornado.lattice{no};
wake            = aero.wake;
aoa             = obj.Aero.Tornado.aoa(no);

[t q2 ~]        = size(lattice.VORTEX);


facecol         = [0 0.5 1];
edgecol         = [0.3 0.5 0.7];


if wake.relaxed
    nwake       = lattice.nwake;
    
    wake_in1    = 2:nwake+2;
    wake_in2    = q2-nwake-2:q2-2;
else
    wake_in1    = 1:2;
    wake_in2    = q2-2:q2-1;
end

global makeplots

if makeplots
    h = obj.Controller.getFigure;
    
    % Wing surface
    g       = fill3(lattice.XYZ(:,:,1)',lattice.XYZ(:,:,2)',lattice.XYZ(:,:,3)','w');
    hold on;
    
    main_index      = obj.Aero.Tornado.geo.main_index;
    mirror_index    = obj.Aero.Tornado.geo.mirror_index;
    
    % Routine to plot clean surfaces on the wake sheet
    for i = 1:size(main_index,1)
        
        main_in             = main_index(i,1)  :main_index(i,2);
        mirr_in             = mirror_index(i,1):mirror_index(i,2);
        
        COMPOUNDmain        = [];
        COMPOUNDmirr        = [];
        
        COMPOUNDmain(:,:,1) = [lattice.VORTEX(main_in,wake_in1,1); fliplr(lattice.VORTEX(main_in,wake_in2+1,1))];
        COMPOUNDmain(:,:,2) = [lattice.VORTEX(main_in,wake_in1,2); fliplr(lattice.VORTEX(main_in,wake_in2+1,2))];
        COMPOUNDmain(:,:,3) = [lattice.VORTEX(main_in,wake_in1,3); fliplr(lattice.VORTEX(main_in,wake_in2+1,3))];
        
        [~,unique_x] = unique(COMPOUNDmain(:,:,1),'rows');
        [~,unique_y] = unique(COMPOUNDmain(:,:,2),'rows');
        [~,unique_z] = unique(COMPOUNDmain(:,:,3),'rows');
        
        plot_main	= union(union(unique_x,unique_y,'stable'),unique_z,'stable');
        
        
        % Wake surface
        surf(   COMPOUNDmain(plot_main,:,1) , COMPOUNDmain(plot_main,:,2) , COMPOUNDmain(plot_main,:,3) ,...
            'FaceColor',facecol,'FaceAlpha',0.5,'EdgeColor',edgecol  );
        
        if mirr_in(1) ~= 0
            
            COMPOUNDmirr(:,:,1) = [lattice.VORTEX(mirr_in,wake_in1,1); fliplr(lattice.VORTEX(mirr_in,wake_in2+1,1))];
            COMPOUNDmirr(:,:,2) = [lattice.VORTEX(mirr_in,wake_in1,2); fliplr(lattice.VORTEX(mirr_in,wake_in2+1,2))];
            COMPOUNDmirr(:,:,3) = [lattice.VORTEX(mirr_in,wake_in1,3); fliplr(lattice.VORTEX(mirr_in,wake_in2+1,3))];
            
            [~,unique_x] = unique(COMPOUNDmirr(:,:,1),'rows');
            [~,unique_y] = unique(COMPOUNDmirr(:,:,2),'rows');
            [~,unique_z] = unique(COMPOUNDmirr(:,:,3),'rows');
            
            plot_mirr 	= union(union(unique_x,unique_y,'stable'),unique_z,'stable');
            
            
            surf(   COMPOUNDmirr(plot_mirr,:,1) , COMPOUNDmirr(plot_mirr,:,2) , COMPOUNDmirr(plot_mirr,:,3) ,...
                'FaceColor',facecol,'FaceAlpha',0.5,'EdgeColor',edgecol  );
            
        end
        
        
        view([-70 20])
        axis equal;
        axis off;
        axis vis3d;
        axis auto;
        
    end
    
    hold off
    PlotTool.addPlot(h,'Wake Visualisation',class(obj));
end

run@AnalysisModule(obj);

end

