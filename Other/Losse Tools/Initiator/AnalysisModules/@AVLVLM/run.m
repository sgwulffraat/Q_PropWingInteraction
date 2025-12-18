function run(obj)
%RUN Run method of the AVLVLM module

%%% Preserving already existing AVL results
if isfield(obj.ModuleInput,'SavePrevResults') && obj.ModuleInput.SavePrevResults
    PrevRes = obj.Controller.getModuleResults('AVLVLM');
end

% Get Control Allocation method setting
CruiseTrimPitchCA = obj.Controller.getSetting('CATrim_CruiseTrimPitchCA');

% Create a unique file id 
obj.Data.FileId = randstr(10);

%% clean AVL directory
AVLDir = strcat('External',filesep,'AVL',filesep);

delete([AVLDir obj.Data.FileId '*.dat']);
delete([AVLDir obj.Data.FileId '*.avl']);
delete([AVLDir obj.Data.FileId '*.key']);
if ismac
    warning off;
    delete([AVLDir obj.Data.FileId 'fort.6']);
    warning on;
end

%% Create aircraft geometry input
[Input,airfoilList,controlList] = obj.createInput(AVLDir);
inputFile = [obj.Data.FileId '_aircraft.avl'];
% obj.writeInput(Input,AVLDir,inputFile);
% obj.writeAirfoils(AVLDir,airfoilList);
% Engines = obj.Aircraft.findPart('Engine');

%% MODIFICATIONS

if isfield(obj.ModuleInput,'OffDesignCruise') && obj.ModuleInput.OffDesignCruise
    if isfield(obj.ModuleInput,'Altitude')
        Altitude = obj.ModuleInput.Altitude;
    else
        Altitude = obj.Aircraft.Requirements.Altitude;
    end
    ATM = Atmosphere(Altitude);
    
    if isfield(obj.ModuleInput,'Mach')
        Mach = obj.ModuleInput.Mach;
    else
        Mach = obj.Aircraft.Requirements.CruiseMach;
    end
    Input.Mach = Mach;
    
    if isfield(obj.ModuleInput,'WeightMethod')
        if isfield(obj.ModuleInput,'Mission')
            WeightMethod = obj.ModuleInput.WeightMethod;
            Mission = obj.ModuleInput.Mission;
            WeightResults = obj.Controller.getModuleResults(WeightMethod);
            MTOM = WeightResults.(Mission).MTOM;
            if isfield(obj.ModuleInput,'CG')
                GeoRef = obj.ModuleInput.CG;
            else
                GeoRef = WeightResults.(Mission).CG;
            end
        else
            WeightMethod = obj.ModuleInput.WeightMethod;
            WeightResults = obj.Controller.getModuleResults(WeightMethod);
            MTOM = WeightResults.HarmonicMission.MTOM;
            if isfield(obj.ModuleInput,'CG')
                GeoRef = obj.ModuleInput.CG;
            else
                GeoRef = WeightResults.HarmonicMission.CG;
            end
        end
    elseif isfield(obj.ModuleInput,'Mass')
        MTOM = obj.ModuleInput.Mass;
        GeoRef = obj.ModuleInput.GeoRef;
    elseif isfield(obj.ModuleInput,'CG')
        GeoRef = obj.ModuleInput.CG;
    end

    RunName = strcat('Mach',strrep(num2str(Mach),'.',''),'RunMode',obj.ModuleInput.RunMode);
else
    Altitude = obj.Aircraft.Requirements.Altitude;
    ATM = Atmosphere(Altitude);
    Mach = obj.Aircraft.Requirements.CruiseMach;
    WeightResults = obj.Controller.getModuleResults('Class2WeightEstimation');
    MTOM = WeightResults.HarmonicMission.MTOM;
    RunName = 'DesignCruise';
end



Airspeed = Mach * ATM.SpeedOfSound;
Sref = Input.Reference(1);

% EndCruiseMass = ClassIIResults.MTOMMission.EndCruiseMass;
%
% ATM2 = Atmosphere(0);
% EngineType = Engines{1}.Type;
% switch EngineType
% case 'TurboFan'
%     Airspeed2 = 0.5 * ATM2.SpeedOfSound;
% case 'TurboProp'
%     Airspeed2 = 0.5 * ATM2.SpeedOfSound;
% end
%
% CL_Buffet = (MTOM*ATM2.Gravity) / (0.5*ATM2.Density*Airspeed2^2*Sref);
% CL_MTOM = (MTOM*ATM.Gravity) / (0.5*ATM.Density*Airspeed^2*Sref);
% CL_EndCruise = (EndCruiseMass*ATM.Gravity) / (0.5*ATM.Density*Airspeed^2*Sref);
%
% CLs = [CL_MTOM nMax*CL_Buffet CL_EndCruise];


if CruiseTrimPitchCA % only go into the following code, if it is required to trim the model, using CA methods
    %% Trim the aircraft using CA methods
    
    % Saving controlList
    savedControlList = controlList;
    
    for cl = 1:length(CLs)
        
        % restore controlList
        controlList = savedControlList;
        
        % run AVL once untrimmed
        AVLResults = obj.runAVL('normal',Input,AVLDir,inputFile,CLs(cl),controlList,false);
        
        % --- Set several error values ---
        CL_cruise_error = obj.Controller.getSetting('CATrim_CL_cruise_error'); % [%] what %-error is allowed for the Lift to be obtained in the CAA methods - no smaller than 0.1%
        Cm_max_error = obj.Controller.getSetting('CATrim_Cm_max_error');    % [deg] how much degrees of alpha can Cm be off in order to be trimmed - no smaller than 0.1deg
        e = obj.Controller.getSetting('CATrim_e');               % setting distribution between solving CA problem and keeping u low, fxp_method
        J_error = obj.Controller.getSetting('CATrim_J_error');       % difference between two subsequent J(u) values for FXP to stop
        loop_break = obj.Controller.getSetting('CATrim_loop_break');     % when should the loop stop, if no convergence is obtained.
        
        methods = {'dc','fxp','da','all'};  % list the various possible routines to be run, 'all' must be last!
        method = obj.Controller.getSetting('CATrim_CADefaultMethod'); % select here which method should be run
        
        CATrim_MethodOverride = obj.Controller.getSetting('CATrim_MethodOverride');
        configs = CATrim_MethodOverride(1:2:length(CATrim_MethodOverride));
        methodChanges = CATrim_MethodOverride(2:2:length(CATrim_MethodOverride));
        
        if ismember(obj.Aircraft.Type,configs)
            method = char(methodChanges(ismember(configs,obj.Aircraft.Type)));
        end
        
        %         obj.showMessage(['Trimming aircraft with ' method ' method']);
        
        % set/obtain other values
        CS_min = obj.Controller.getSetting('CATrim_CS_min');
        CS_max = obj.Controller.getSetting('CATrim_CS_max');
        
        % Running the control allocation and achieving the right CL
        if strcmp(method,'all')
            methodlist = methods(1:length(methods)-1)';
        else
            methodlist = {method};
        end
        
        symmetricRun = obj.Controller.getSetting('AVLSymmetricRun');
        controlListAVL = controlList; % save controlList for AVL-usage
        if ~symmetricRun % adapt the controlList for the trimroutine, as the LHS and RHS should be deflected symmetrically
            locationElev_RHS = regexp(obj.Aircraft.Parts.RHSWing.Controls,'elevator\d','match');
            locationElev_LHS = regexp(obj.Aircraft.Parts.LHSWing.Controls,'elevator\d','match');
            for elevName_i = 1:length(locationElev_RHS)
                elevChange_RHS = false;
                elevChange_LHS = false;
                if ~isempty(locationElev_RHS{elevName_i})
                    elevName_RHS = char(locationElev_RHS{elevName_i}); %{elevs}
                    elevChange_RHS = true;
                end
                if ~isempty(locationElev_LHS{elevName_i})
                    elevName_LHS = char(locationElev_LHS{elevName_i}); %{elevs}
                    elevChange_LHS = true;
                end
                if elevChange_RHS && elevChange_LHS
                    % create updated controlList
                    controlList = controlList(~ismember(controlList,elevName_LHS)); %remove LHS wing elevator from the list
                    controlList = regexprep(controlList,elevName_RHS,(strcat(elevName_RHS,elevName_LHS))); % put combination of LHS and RHS in the controlList instead of only RHS
                    AVLResults.Derivatives.(strcat('CL',elevName_RHS,elevName_LHS)) = AVLResults.Derivatives.(strcat('CL',elevName_RHS))+AVLResults.Derivatives.(strcat('CL',elevName_LHS));
                    AVLResults.Derivatives.(strcat('Cm',elevName_RHS,elevName_LHS)) = AVLResults.Derivatives.(strcat('Cm',elevName_RHS))+AVLResults.Derivatives.(strcat('Cm',elevName_LHS));
                    AVLResults.Derivatives.(strcat('CD',elevName_RHS,elevName_LHS)) = AVLResults.Derivatives.(strcat('CD',elevName_RHS))+AVLResults.Derivatives.(strcat('CD',elevName_LHS));
                elseif (elevChange_RHS && ~elevChange_LHS) || (~elevChange_RHS && elevChange_LHS)
                    fprintf(2,'The LHS and RHS of the wing are not symmetrically defined\n')
                    break
                end
            end
        end
        controlListTrim = controlList; % save this controlList for trim purposes
        
        control_notdouble = zeros(1,length(controlListTrim));
        for control_idx = 1:length(controlListTrim) % create a vector showing the not changed controls from controlListTrim wrt AVL
            if any(strcmp(controlListTrim(control_idx),controlListAVL) == 1)
                control_notdouble(control_idx) = 1;
            end
        end
        control_double = not(control_notdouble);
        control_double = control_double'+1; % assuming there are two wings over
        %     which the deflections is divided, here the multiplication vector
        %    (with 2 and 1) is created by which the maximum deflections will be
        %     multiplied, in order to keep consistency
        CDi_trimAVL = zeros(length(methodlist),1);
        
        for method_i = 1:length(methodlist)
            method = char(methodlist(method_i));
            for i = 1:length(controlList)
                Lmat (1,i) = AVLResults.Derivatives.(strcat('CL',controlList{i}));
                B(1,i) = AVLResults.Derivatives.(strcat('Cm',controlList{i}));
                B(2,i) = AVLResults.Derivatives.(strcat('CD',controlList{i}));
            end
            
            CL_alphaAVL =  deg2rad(AVLResults.Derivatives.CLa); % AVL calculates the derivative for [rad^-1], instead, should be [deg^-1] to be used here
            Cm_alphaAVL = deg2rad(AVLResults.Derivatives.Cma); % AVL calculates the derivative for [rad^-1], instead, should be [deg^-1] to be used here
            
            % set up CA problem and run the different CA algorithms
            % it is 'hardcoded', but difficult to change or set in settings, so left like this
            u_min = CS_min.*ones(length(B(1,:)),1); % these lowerbounds are used here to clip u-vector
            u_max = CS_max.*ones(length(B(1,:)),1); % these upperbounds are used here to clip u-vector
            if strcmp(obj.Aircraft.Type,'OvalBlendedWingBody')
                u_min = CS_min.*control_double; % as the ovalBWB is run symmetrically for both wings, the minimum deflection is multiplied with the control-double vector
                u_max = CS_max.*control_double; % as the ovalBWB is run symmetrically for both wings, the maximum deflection is multiplied with the control-double vector
            end
            CAA.Setup.Wm = eye(length(B(:,1)));    % a weighting matrix for defining importance of desired moment output elements, vector m
            CAA.Setup.Wu = eye(length(B(1,:)));    % a weighting matrix for defining importance of deflection of CSes, elements in vector u
            CAA.Setup.u0 = zeros(length(B(1,:)),1); % starting point of the iteration for FXP method
            CAA.Setup.ud = zeros(length(B(1,:)),1); % desired control vector ud, in this case zero deflection of all CS is desired
            
            % initializing variables
            alphaAVL = AVLResults.Alpha; % take the AoA for which the clean configuration reaches CL_cruise
            uAVL = zeros(length(B(1,:)),1); % as AVL is not trimming the aircraft, the deflection stemming from AVL is 0 for all CSes
            CLAVL = AVLResults.CL;
            Cm_desAVL = -AVLResults.Cm; % this is the initial moment equation at c.o.g. determining what Cm is to be achieved by u
            AVLcount = 0; % AVL is run 0 additional times for Control Allocation up till now
            
            % go into loop to trim and stay in loop as long as CL and Cm are
            % not within the set error-range compared to AVL results
            while abs(((CLAVL - CLs(cl))/CLs(cl))*100) >= CL_cruise_error || abs(Cm_desAVL)/abs(Cm_alphaAVL) >= Cm_max_error
                % update all values to the data from AVL
                alpha = alphaAVL;
                u = uAVL;
                CL = CLAVL;
                Cm_des = Cm_desAVL;
                Cm_alpha = Cm_alphaAVL;
                CL_alpha = CL_alphaAVL;
                
                CD_des = obj.Controller.getSetting('CATrim_CD_des'); % the desired drag coefficient (not much is done with it)
                whilecount = 0; % set counter to see how often the loop is performed
                saturation = zeros(length(B(1,:)),1);
                CAA.Setup.delta_u_min = u_min-u;         % these lowerbounds are used in the CAA functions to clip and adjust delta_u
                CAA.Setup.delta_u_max = u_max-u;         % these upperbounds are used in the CAA functions to clip and adjust delta_u
                
                % trim the aircraft model offline (not using AVL directly),
                % based on the data from AVL, until within set error for CL and
                % Cm
                while abs(((CL - CLs(cl))/CLs(cl))*100) >= CL_cruise_error || abs(Cm_des)/abs(Cm_alpha) >= Cm_max_error
                    m_des = [Cm_des; CD_des];
                    switch method
                        case 'da'
                            [delta_u] = daMethod(obj, B, m_des, CAA); % go into direct allocation method
                        case 'dc'
                            [delta_u] = dcMethod(obj, B, m_des, u, CAA, saturation); % do the daisy-chain method
                        case 'fxp'
                            [delta_u] = fxpMethod(obj, B, m_des, CAA, e, J_error); % go through the fixed-point iteration method
                    end
                    u = u + delta_u;
                    CAA.Setup.delta_u_min = CAA.Setup.delta_u_min - delta_u;% adjust the bounds for the CAA methods
                    CAA.Setup.delta_u_max = CAA.Setup.delta_u_max - delta_u;% adjust the bounds for the CAA methods
                    u = max(u_min,min(u,u_max));% saturation function, clipping variables to min or max
                    saturation(u==u_max|u==u_min) = true; % update the saturation vector, if saturated
                    saturation(u~=u_max&u~=u_min) = false; % update the saturation vector, if not saturated
                    
                    % the trim function - changing the alpha, to obtain CL_cruise, and recalculating the moment at that alpha
                    [CL, alpha, Cm_des] = trim(obj, CL, CLs(cl), Cm_des, alpha, CL_alpha, Cm_alpha, delta_u, Lmat, B);
                    whilecount = whilecount+1;
                    if whilecount > loop_break
                        CL_error = (CL - CLs(cl))/CLs(cl)*100;
                        Cm_error = (Cm_des)/Cm_alpha*100;
                        %         fprintf(2,'Method %s reached an infinite loop and is terminated, the correct deflection u could not be obtained \n CL deviates %d%% from CL_cruise \n Cm_des deviates %d [deg] from Cm\n', method, CL_error, Cm_error)
                        break
                    end
                end
                %             if all(saturation==1)
                %                   fprintf(2,'The %s method was run %d times. All control surfaces are saturated, solution could not be obtained!!!\n', method, whilecount);
                %             else
                %                   fprintf(1,'The %s method was run %d times before being trimmed in pitch\n', method, whilecount);
                %             end
                AVLResults.CAMethod.(strcat(methodlist{method_i},'Alpha')) = alpha;
                AVLResults.CAMethod.(strcat(methodlist{method_i},'CL')) = CL;
                AVLResults.CAMethod.(strcat(methodlist{method_i},'Cm')) = -Cm_des; % Cm_des = -Cm in the trim function
                if symmetricRun
                    for i=1:length(controlList)
                        AVLResults.CAMethod.(strcat(methodlist{method_i},controlList{i})) = u(i); % this is linked to the B and Lmat matrices (order of CSes
                    end
                elseif ~symmetricRun
                    %  divide the deflection vector back into the old structure of controlListAVL
                    locationCS = regexp(controlListTrim,'elevator\d*','match');
                    for i = 1:length(locationCS)
                        sublocationCS = locationCS{i};
                        for j = 1:length(sublocationCS)
                            AVLResults.CAMethod.(strcat(methodlist{method_i},sublocationCS{j})) = u(i)/(length(sublocationCS));
                        end
                    end
                    controlList = controlListAVL;
                end
                
                deflections = cellfun(@(control) AVLResults.CAMethod.(strcat(methodlist{method_i},control)), controlList);
                
                % run AVL
                runResults = obj.runAVL('CA',Input,AVLDir,inputFile,alpha,controlList,deflections);
                
                AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Alpha = runResults.Alpha;
                AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).CL = runResults.CL;
                AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Cm = runResults.Cm;
                AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).CD = runResults.CD;
                AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Oswald = runResults.Oswald;
                
                for i = 1: length(controlList)
                    AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).(controlList{i}) = runResults.(controlList{i});
                end
                
                AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Derivatives.CLa = runResults.Derivatives.CLa;
                AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Derivatives.Cma = runResults.Derivatives.Cma;
                
                for i = 1:length(controlList)
                    AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Derivatives.(strcat('CL',controlList{i})) = runResults.Derivatives.(strcat('CL',controlList{i}));
                    AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Derivatives.(strcat('Cm',controlList{i})) = runResults.Derivatives.(strcat('Cm',controlList{i}));
                    AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Derivatives.(strcat('CD',controlList{i})) = runResults.Derivatives.(strcat('CD',controlList{i}));
                end
                
                CLAVL = AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).CL;
                Cm_desAVL = -AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Cm;
                Cm_alphaAVL = deg2rad(AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Derivatives.Cma); % AVL calculates the derivative for [rad^-1], instead, should be [deg^-1] to be used here
                CL_alphaAVL =  deg2rad(AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Derivatives.CLa); % AVL calculates the derivative for [rad^-1], instead, should be [deg^-1] to be used here
                
                for i = 1:length(controlList)
                    uAVL(i,1) = AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).(controlList{i});
                end
                
                if ~symmetricRun % combine the deflection from AVL again into deflection for the trim routine
                    uTrim = zeros(length(controlListTrim),1);
                    locationCS = regexp(controlListTrim,'elevator\d','match');
                    for i = 1:length(locationCS)
                        sublocationCS = locationCS{i};
                        uTrimloop = zeros(length(controlList),1); % controlList = controlListAVL here
                        for j = 1:length(controlList)
                            if ~isempty(find(strcmp(sublocationCS,controlList{j}), 1))
                                uTrimloop(j,1) = uAVL(j,1);
                            end
                        end
                        uTrim(i) = sum(uTrimloop);
                    end
                    uAVL = uTrim;
                end
                
                alphaAVL = AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Alpha;
                
                if ~symmetricRun % first conmbine the derivatives from LHS and RHS, in order to be able to calculate the deflection of both sides for the asymmetric case
                    for elevName_i = 1:length(locationElev_RHS)
                        elevChange_RHS = false;
                        elevChange_LHS = false;
                        if ~isempty(locationElev_RHS{elevName_i})
                            elevName_RHS = char(locationElev_RHS{elevName_i}); %{elevs}
                            elevChange_RHS = true;
                        end
                        if ~isempty(locationElev_LHS{elevName_i})
                            elevName_LHS = char(locationElev_LHS{elevName_i}); %{elevs}
                            elevChange_LHS = true;
                        end
                        if elevChange_RHS && elevChange_LHS
                            AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Derivatives.(strcat('CL',elevName_RHS,elevName_LHS)) = AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Derivatives.(strcat('CL',elevName_RHS))+AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Derivatives.(strcat('CL',elevName_LHS));
                            AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Derivatives.(strcat('Cm',elevName_RHS,elevName_LHS)) = AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Derivatives.(strcat('Cm',elevName_RHS))+AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Derivatives.(strcat('Cm',elevName_LHS));
                            AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Derivatives.(strcat('CD',elevName_RHS,elevName_LHS)) = AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Derivatives.(strcat('CD',elevName_RHS))+AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Derivatives.(strcat('CD',elevName_LHS));
                        elseif (elevChange_RHS && ~elevChange_LHS) || (~elevChange_RHS && elevChange_LHS)
                            fprintf(2,'The LHS and RHS of the wing are not symmetrically defined\n')
                            break
                        end
                    end
                    controlList = controlListTrim;
                end
                % update the various derivatives
                for i = 1:length(controlList)
                    Lmat (1,i) = AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Derivatives.(strcat('CL',controlList{i}));
                    B(1,i) = AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Derivatives.(strcat('Cm',controlList{i}));
                    B(2,i) = AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).Derivatives.(strcat('CD',controlList{i})); % deze slaat nergens op! -------------------
                end
                AVLcount = AVLcount+1;
                if AVLcount > loop_break
                    obj.showMessage(['AVL was run ' num2str(AVLcount) ' additional times for the ' method ' method, but could not converge and is therefore terminated']);
                    break
                end
                % Remove used files in between, to make sure the .key and .dat files are updated
                delete([AVLDir obj.Data.FileId '*echo.dat']);
                delete([AVLDir obj.Data.FileId '*stripforces.dat']);
                delete([AVLDir obj.Data.FileId '*coefficients.dat']);% these have to be deleted to operate
                delete([AVLDir obj.Data.FileId '*.key']);
                if ismac
                    warning off;
                    delete([AVLDir obj.Data.FileId 'fort.6']);
                    warning on;
                end
                
            end
            if AVLcount <= loop_break
                %                 fprintf(1,'AVL was run %d additional times for the %s method, and converged within margin\n', AVLcount, method)
            end
            CDi_trimAVL(method_i) = AVLResults.CAMethod.(strcat(methodlist{method_i},'AVL')).CD;
        end
        if length(CDi_trimAVL) >= 2 && all(CDi_trimAVL == CDi_trimAVL(1))
            AVLResults.CAMethod.minCDi_CA = 'all'; % if the methods have the same result for CD, minimum CA method is not present, so "all" are minimum
        else
            [~, CA_idx] = min(CDi_trimAVL);
            AVLResults.CAMethod.minCDi_CA = methodlist{CA_idx};
        end
        results(cl) = AVLResults;
    end
    
elseif strcmp(RunName,'DesignCruise')

    obj.writeInput(Input,AVLDir,inputFile);

    CLlow = 0.1;
    CLcruise = MTOM*ATM.Gravity/(0.5*ATM.Density*Airspeed^2*Sref);
    CLhigh = 0.75*obj.Controller.Aircraft.PerformanceParameters.CLmaxClean;
    

    nHigh = 0.5*ATM.Density*Airspeed^2*Sref*CLhigh/(MTOM*ATM.Gravity);
    
    nMax = obj.Controller.getSetting('MaxLoadFactor');
    
    %Case emwet -> 2.5g pull up at Mmo/Vmo and the respective altitude!;
    %whichever is more critical
    %e.g. for A320
    %       SL - 25,000     25,000 - 39000 
    %Vmo/Mmo    350             .82 
       
    %from quick calculation for A320, critical case would be Vmo @  25000ft for A320
    % which is roughly equivalent to Mcr + 0.04 @ Hcruise + 3000ft
    %For many aircraft Mmo ~= 0.04+Mcr; @~hcr+3000ft
    ATMpullup = Atmosphere(ft2m(3000)+Altitude); 
    Airspeedpullup = (0.04+Mach)*ATMpullup.SpeedOfSound;
    CL_pullup = nMax*((MTOM*ATMpullup.Gravity) / (0.5*ATMpullup.Density*Airspeedpullup^2*Sref));
    
    CLs = [CLlow CLcruise CLhigh CL_pullup];
%     CLs = [CLlow CLcruise CLhigh];
    % set deflections of control surfaces to zero, elevator trim constraint set within runAVL
    deflections = zeros(1,length(controlList));
    
    %% Trim the aircraft using AVL
    results = obj.runAVL('cl',Input,AVLDir,inputFile,CLs,controlList,deflections,true);
    
    obj.Results.(RunName).CLlow = results(1);
    obj.Results.(RunName).Cruise = results(2);
    obj.Results.(RunName).CLHigh = results(3);
    obj.Results.(RunName).CLHigh.CL = CLhigh;    
    obj.Results.(RunName).CLHigh.n = nHigh;
   
    obj.Results.(RunName).CLPullup = results(4);
    obj.Results.(RunName).CLPullup.CL = CL_pullup;
    obj.Results.(RunName).CLPullup.n = nMax;
%     
%     [alphas,idx] = sort(arrayfun(@(i) results(i).Alpha,1:3));
%     obj.Results.(RunName).Polar.Alphas = alphas;
%     obj.Results.(RunName).Polar.CLs = arrayfun(@(i) results(i).CL,idx);
%     obj.Results.(RunName).Polar.CDs = arrayfun(@(i) results(i).CD,idx);

    
elseif isfield(obj.ModuleInput,'RunMode')
    deflections = zeros(1,length(controlList));
    switch obj.ModuleInput.RunMode
        case 'CL'
            CLs = obj.ModuleInput.CL;
            obj.writeInput(Input,AVLDir,inputFile);
            results = obj.runAVL('normal',Input,AVLDir,inputFile,CLs,controlList,true);
        case 'Mass'
            CLs = MTOM*ATM.Gravity/(0.5*ATM.Density*(Mach*ATM.SpeedOfSound)^2*Sref);
        case 'CG'
            for i = 1:size(GeoRef,1)
                if isfield(obj.ModuleInput,'CL')
                    CLs = obj.ModuleInput.CL;
                else
                    CLs = MTOM.*ATM.Gravity./(0.5*ATM.Density*(Mach*ATM.SpeedOfSound)^2*Sref);
                    
                end
                Input.GeoRef = GeoRef(i,:);
                
                if isfield(obj.ModuleInput,'Trimmed')
                    AVLtrim = obj.ModuleInput.Trimmed;
                else
                    AVLtrim = true;
                end
                
                obj.writeInput(Input,AVLDir,inputFile);
                obj.Results.(RunName).(strcat(obj.ModuleInput.RunMode,num2str(i))) = ...
                    obj.runAVL('cl',Input,AVLDir,inputFile,CLs,controlList,deflections,AVLtrim);
            end
            obj.Results.(RunName).Type = obj.ModuleInput.RunMode;
    end
end

% obj.Results.(RunName).Cruise = results(2);
% obj.Results.(RunName).CLHigh = results(3);
% obj.Results.(RunName).CLHigh.CL = CLhigh;
% obj.Results.(RunName).CLHigh.n = nHigh;
% 
% [alphas,idx] = sort(arrayfun(@(i) results(i).Alpha,1:3));
% obj.Results.(RunName).Polar.Alphas = alphas;
% obj.Results.(RunName).Polar.CLs = arrayfun(@(i) results(i).CL,idx);
% obj.Results.(RunName).Polar.CDs = arrayfun(@(i) results(i).CD,idx);



% 
% %% Trimmed drag curve vs CG (used only for MissionAnalysis module)
% if isfield(obj.ModuleInput,'Trimmed')
%     WeightResults = obj.Controller.getModuleResults('Class2WeightEstimation');
%     CG = Input.GeoRef;
%     CGs(1,:) = CG;
%     CGs(2,:) = max(WeightResults.MissionCG.Harmonic);
%     CGs(3,:) = min(WeightResults.MissionCG.Harmonic);
%     CL = obj.Results.Polar.CLs;
%     CDi = obj.Results.Polar.CDs;
%     dragPolar(1,:) = polyfit(CL.^2,CDi,1);
% 
%     for i = 2:3 
%         Input.GeoRef = CGs(i,:);
%         obj.writeInput(Input,AVLDir,inputFile);
%         results = obj.runAVL('normal',Input,AVLDir,inputFile,CLs,controlList,true);
%         [alphas,idx] = sort(arrayfun(@(i) results(i).Alpha,1:3));
%         CL = arrayfun(@(i) results(i).CL,idx);
%         CDi = arrayfun(@(i) results(i).CD,idx);
%         dragPolar(i,:) = polyfit(CL.^2,CDi,1);
%     end
%     polar = polyfit(CGs(:,1)',dragPolar(:,1)',2);
%     obj.Results.RunName.Polar.trimmed = polar;
% end
% 
% Remove used files
delete([AVLDir obj.Data.FileId '*.dat']);
delete([AVLDir obj.Data.FileId '*.avl']);
delete([AVLDir obj.Data.FileId '*.key']); % is already thrown away, but be sure it is gone (especially in case of 'break')
if ismac
    warning off;
    delete([AVLDir obj.Data.FileId 'fort.6']);
    warning on;
end

% Writing previous runcases, same run names overwritten with new values by mergeStruct priority
if isfield(obj.ModuleInput,'SavePrevResults') && obj.ModuleInput.SavePrevResults
    obj.Results = mergeStructs(obj.Results,PrevRes);
end


run@AnalysisModule(obj);

end

