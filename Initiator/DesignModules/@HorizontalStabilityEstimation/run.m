function run(obj)

    if strcmpi(obj.Aircraft.Type,'Prandtl')
        run@DesignModule(obj);
        return;
    end
% %% HorizontalStabilityEstimation performs the longitudinal stability design
% % of the aircraft. Wing longitudinal position is varied to result in the
% % smallest required stabilizing surfaces that satisfy the stability and
% % controllability limits.
% 
% % Outstanding issues: - landing flare, go around, dynamic
% %                       stability and in/out of ground effect limits are not
% %                       implemented due to lack of accuracy with the methods
% %                     - Canard and threesurface aircraft have not yet been
% %                       implemented
% 
% % Propeller implementation (Tom Schouten): 
% %                      -    Longitudinal equilibrium, control at stall and
% %                           takeoff rotation are implemented. Additional
% %                           limits mentioned above can be considered.
% %                      -    Rotation limit has been derived from scratch
% %                           from Torenbeek (previous 3(!) implementations had
% %                           varying output.
% %                      -    Methods can be adapted to canard and 3-surface
% %                           with minimal effort as the methods cycle for
% %                           each lifting surface
% %                       -   Other aircraft need to relate the final result,
% %                           the tail area ratio Sh/S, to the desired
% %                           output. One way of doing so is using substitute
% %                           surfaces that map the unconventional design to
% %                           a more conventional aircraft layout, as to
% %                           apply the methods described here.
% %                       -   Compared to turbofan, the turboprop
% %                           implementation uses power-off and power-on as
% %                           distinct analysis phases. This is due to the 
% %                           major influence of propeller forces and 
% %                           slipstream on the aircraft performance. When
% %                           unaffected by these influences, power-on ==
% %                           power-off
% 
% 
% % Written by: Malcom Brown - 2016
% % Modifyed by: Nick van den Dungen - 2016
% %              Tom Schouten - 2018 
% 
% %%
% Engine = obj.Aircraft.findPart('Engine');
% Type        = Engine{1}.Type;
% moduleDidRun = false;
% 
% switch Type
%     %% Turbofan and Ducted Fans
% %     case {'TurboFan', 'DuctedFan', 'TurboProp'}
%     case {'TurboFan','BoostedTurboFan','ElectroFan'}
%         if strcmpi(obj.Aircraft.Type,'Conventional') || strcmpi(obj.Aircraft.Type,'Bizjet')
% 
%             %while loop to converge on tail position, it shifts around!
%             maxiter = 20;
%             error = 1;
%             iter = 0;
% 
%             while error >= 1e-4 && iter < maxiter
%             % Set up input structure for methods
%                 [AircraftData, Aero] = InputVariables(obj);
% 
%                 % determine the downwash gradient at the horizontal tail or canard
%                 [DECDA, DEHDA] = FlowInterference(obj,AircraftData);
% 
%                 % Use the digital Datcom method to calculate wing pitching moment
%                 % this is independent of wing position and can be done once outside the optimiser
%                 [Aero] = DatcomPitchMoment(obj,Aero);
% 
%                 % Determine the CG shift with wing at fore and aft positions
%                 [AircraftData] = LoadingDiagram(obj,AircraftData);
% 
%                 % Determine combination of wing position and tail area ratio
%                 % through scissor plot method           
% 
%                 [Output,WingApexOpt] = TailAnalysis(obj,0.1,0.9,Aero,AircraftData,DEHDA,1);
% 
%                 %% Update Parameters
% 
%                 % Re-design the tail planform based upon the new optimum area
%                 [obj,Planform] = PlanformDesign(obj,Output,WingApexOpt);
% 
%                 %get original data                
%                 Wing = obj.Aircraft.findPart('MainWing');
%                 Fuselage = obj.Aircraft.findPart('Fuselage');
%                 wingApexInit = Wing.Position(1);
%                 
%                 % Apply the new tail design and wing position to Initiator objects
%                 ApplyChanges(obj,AircraftData,WingApexOpt,Planform);
%                 
%                 iter = iter +1;
% 
%                 error  = abs(wingApexInit-WingApexOpt)/Fuselage.Length;
%             end
%             if iter >= maxiter
%                 warning('Tailsizing did not converge');
%             end                
%             moduleDidRun = true;
%         end
%         
%         %% Turboprop
%     case {'TurboProp','ElectroProp'}
%         if strcmpi(obj.Aircraft.Type,'Conventional') || strcmpi(obj.Aircraft.Type,'Bizjet') 
%             
%             %while loop to converge on tail position, it shifts around!
%             maxiter = 20;
%             error = 1;
%             iter = 0;
%             
%             while error >= 1e-4 && iter < maxiter
%                 % Set up input structure for methods
%                 [AircraftData, Aero] = InputVariables(obj);
%                 
%                 % Use the digital Datcom method to calculate wing pitching moment
%                 %(independent of wing position and can be done once)
%                 [Aero] = DatcomPitchMoment(obj,Aero);
%                 
%                 %MH: I found too much non-generic beun.. This cannot simply
%                 %be trusted
%                 
%                 % determine the downwash gradient at the horizontal tail or canard
%                 [DECDA, DEHDA] = FlowInterference(obj,AircraftData);
%                 
% % % %                 % Three cases are created, one for each flight phase
% % % %                 % These are take-off, landing and cruise and affect power
% % % %                 % setting, flap setting, velocity and atmospheric conditions
% % % %                 cases = CreateFlightCases(obj,Aero);
% % % %                 % Iterate per case to obtain the properties for tail sizing
% % % %                 for i = 1:length(cases)
% % % %                     % Determine the downwash gradient at the horizontal tail or canard
% % % %                     % also creates the engine-off clean wing lift results for later
% % % %                     [DECDA,DEHDA,cases{i}.Flow] = FlowInterferenceProp(obj,AircraftData,cases{i});
% % % %                     % process power-off data for easy access later
% % % %                      cases{i}.PowerOff  = ProcessPowerOff(obj,cases{i});
% % % %                     % determine the geometry and influence of the propeller slipstream
% % % %                      cases{i}.geom      = DownWash(obj,cases{i});
% % % %                     % process data in case of a power-on condition
% % % %                     [cases{i}, Aero]    = ProcessPropPower(obj,cases{i},Aero);    
% % % %                     % Aero struct is appended with section Prop for this data
% % % %                 end
%                 % Determine the CG shift with wing at fore and aft positions
%                 [AircraftData] = LoadingDiagram(obj,AircraftData);
% 
%                 % Determine combination of wing position and tail area ratio
%                 % through scissor plot method           
% 
%                 [Output,WingApexOpt] = TailAnalysis(obj,0.1,0.9,Aero,AircraftData,DEHDA,1);
%                 % Update Parameters
%                 % Re-design the tail planform based upon the new optimum area
%                 [obj,Planform] = PlanformDesign(obj,Output,WingApexOpt);
%               
%                 %get original data                
%                 Wing = obj.Aircraft.findPart('MainWing');
%                 Fuselage = obj.Aircraft.findPart('Fuselage');
%                 wingApexInit = Wing.Position(1);
%                 
%                 % Apply the new tail design and wing position to Initiator objects
%                 ApplyChanges(obj,AircraftData,WingApexOpt,Planform);
%                 
%                 iter = iter +1;
% 
%                 error  = abs(wingApexInit-WingApexOpt)/Fuselage.Length;
%             end
%             if iter >= maxiter
%                 warning('Tailsizing did not converge');
%             end
%             moduleDidRun = true;
%         end        
%         %% Ducted Fans
%     case 'DuctedFan'
%         if isempty(obj.Aircraft.findPart('HorizontalTail')) && isempty(obj.Aircraft.findPart('VerticalTail'))        
%         % Set up input structure for methods
%         [AircraftData, Aero] = InputVariables(obj);
%                             
%         % Use the digital Datcom method to calculate wing pitching moment
%         % this is independent of wing position and can be done once outside the optimiser
%         [Aero] = DatcomPitchMoment(obj,Aero);
%         
%         % Assumptions for wing downwash
%         %equivalentWing = obj.Aircraft.Parts.MainWing.equivalentWing;
%         %DECDA = 0;
%         %DEHDA = 4/(equivalentWing.AR+2);
%         % determine the downwash gradient at the horizontal tail or canard
%         [DECDA, DEHDA] = FlowInterference(obj,AircraftData);
% 
%         
%         % Determine the CG shift with wing at fore and aft positions
%         %[AircraftData] = LoadingDiagramDuctedFan(obj,AircraftData);      
%         [AircraftData] = LoadingDiagram(obj,AircraftData);
% 
%         %  Determine whether the main wing position should be altered to
%         %  optimize for the smallest wing area. Trigger is the module
%         %  input 'MainWingXPosition' (fraction of fuselage length).
% 
%         if ~isfield(obj.ModuleInput,'MainWingXPosition')
%         %    Get wing object and setting for wing shift
%             Wing = obj.Aircraft.findPart('MainWing');
%             WingShift = AircraftData.WingShift*obj.Aircraft.Parts.Fuselage.Length;
%         %    Bounds for optimisation
%             FwdWingApexBnd = Wing.Position(1) - WingShift;
%             AftWingApexBnd = Wing.Position(1) + WingShift;
%         %    optimisation termination option
%             options = optimset('TolX',1e-6);
%         %    call the optimisation which will vary the wing position and determine
%         %    the horizontal tail area required. 
%         %    Wing position resulting in minimum area is chosen
%             WingApexOpt = fmincon(@(WingApex)TailObjective(obj,WingApex,Aero,AircraftData,DECDA,DEHDA,0),Wing.Position(1),[],[],[],[],FwdWingApexBnd,AftWingApexBnd,[],options);
%         else
%             Fuselage = obj.Aircraft.findPart('Fuselage');
%             WingApexOpt = obj.ModuleInput.MainWingXPosition*Fuselage.Length;
%         end
%         % draw the X-plot based on the optimised wing position
%         [Output] = TailObjective(obj,WingApexOpt,Aero,AircraftData,DECDA,DEHDA,1);
% 
% 
%         % Apply the new tail design and wing position to Initiator objects
%         % update duct and prop!        
% 
%         % Re-design the tail planform based upon the new optimum area
%         [obj,Planform] = PlanformDesign(obj,Output,WingApexOpt);                          
% 
%         ApplyChanges(obj,AircraftData,WingApexOpt,Planform);
%         moduleDidRun = true;       
%         end
% end
%         % Make Module Results
%         if moduleDidRun
%             obj.Results                         = Output;
% %         obj.Results.CheckFlags              = HTresNew.CheckFlags;
% %         obj.Results.CLh                     = Aero.CLh;
% %         obj.Results.CL_Tail_Off             = Aero.CL;
% %         obj.Results.StaticMarginOriginal    = HTresNew.StaticMarginOriginal;
% %         obj.Results.StaticMarginNew         = HTresNew.StaticMarginNew;
%         end
% %%
run@DesignModule(obj);
end
