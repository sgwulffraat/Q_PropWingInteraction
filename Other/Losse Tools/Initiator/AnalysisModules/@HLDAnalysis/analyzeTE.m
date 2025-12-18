function [allTEdevices] = analyzeTE(inputs,ModuleAssumptions, EqWing)
%POINT OF ATTENTION: As a kind of rule of thumb, we can say that TE devices are used to meet (almost) the (whole) target CLmax, while LE devices mainly (not only) provide a margin against stall.

%% Load TE flap deflection data
    
    if exist('flap_deflection.mat','file')
        HLDdata = load('flap_deflection.mat');
    else
        error('ErrorTests:convertTest',...
            '-> "flap_deflection.mat" not found');
    end

    % For plain flaps
    deltaC_Cf.PlainFlap.Land = 0;
    deltaC_Cf.PlainFlap.Takeoff = 0;       
    cprime_c.PlainFlap.Land = 1;
    cprime_c.PlainFlap.Takeoff = 1;
    deltaClmax.PlainFlap.Land   = 0.9*ModuleAssumptions.Effectiveness_L;
    deltaClmax.PlainFlap.Takeoff   = 0.9*ModuleAssumptions.Effectiveness_TO;
    
    % For slotted flaps
    deltaC_Cf.SlottedFlap.Land = 0;
    deltaC_Cf.SlottedFlap.Takeoff = 0;       
    cprime_c.SlottedFlap.Land = 1;
    cprime_c.SlottedFlap.Takeoff = 1;
    deltaClmax.SlottedFlap.Land = 1.3*ModuleAssumptions.Effectiveness_L;    
    deltaClmax.SlottedFlap.Takeoff   = 0.9*ModuleAssumptions.Effectiveness_TO;
    
    % For fowler flaps
    deltaC_Cf.FowlerFlap.Land    = interp1( HLDdata.hld_4a(:,1) , HLDdata.hld_4a(:,2) , ModuleAssumptions.FowlerFlap.Deflection_L );
    cprime_c.FowlerFlap.Land = 1 + deltaC_Cf.FowlerFlap.Land * inputs.cf_c_TE;
    deltaClmax.FowlerFlap.Land  = 1.3 * cprime_c.FowlerFlap.Land*ModuleAssumptions.Effectiveness_L;
    
    deltaC_Cf.FowlerFlap.Takeoff    = interp1( HLDdata.hld_4a(:,1) , HLDdata.hld_4a(:,2) , ModuleAssumptions.FowlerFlap.Deflection_TO);
    cprime_c.FowlerFlap.Takeoff = 1 + deltaC_Cf.FowlerFlap.Takeoff * inputs.cf_c_TE;
    deltaClmax.FowlerFlap.Takeoff  = 1.3 * cprime_c.FowlerFlap.Takeoff*ModuleAssumptions.Effectiveness_TO;
    
    % Double slotted flaps
    deltaC_Cf.DoubleSlottedFlap.Land    = interp1( HLDdata.hld_4b(:,1) , HLDdata.hld_4b(:,2) , ModuleAssumptions.DoubleSlottedFlap.Deflection_L );
    cprime_c.DoubleSlottedFlap.Land = 1 + deltaC_Cf.DoubleSlottedFlap.Land * inputs.cf_c_TE;
    deltaClmax.DoubleSlottedFlap.Land  = 1.6 * cprime_c.DoubleSlottedFlap.Land*ModuleAssumptions.Effectiveness_L;
    
    deltaC_Cf.DoubleSlottedFlap.Takeoff    = interp1( HLDdata.hld_4b(:,1) , HLDdata.hld_4b(:,2) , ModuleAssumptions.DoubleSlottedFlap.Deflection_TO);
    cprime_c.DoubleSlottedFlap.Takeoff = 1 + deltaC_Cf.DoubleSlottedFlap.Takeoff * inputs.cf_c_TE;
    deltaClmax.DoubleSlottedFlap.Takeoff  = 1.6 * cprime_c.DoubleSlottedFlap.Takeoff*ModuleAssumptions.Effectiveness_TO;
    
    % Triple slotted flaps - landing
    deltaC_Cf.TripleSlottedFlap.Land    = interp1( HLDdata.hld_4b(:,1) , HLDdata.hld_4b(:,2) , ModuleAssumptions.TripleSlottedFlap.Deflection_L );
    cprime_c.TripleSlottedFlap.Land = 1 + deltaC_Cf.TripleSlottedFlap.Land * inputs.cf_c_TE;
    deltaClmax.TripleSlottedFlap.Land  = 1.9 * cprime_c.TripleSlottedFlap.Land*ModuleAssumptions.Effectiveness_L;
    
    deltaC_Cf.TripleSlottedFlap.Takeoff    = interp1( HLDdata.hld_4b(:,1) , HLDdata.hld_4b(:,2) , ModuleAssumptions.TripleSlottedFlap.Deflection_TO);
    cprime_c.TripleSlottedFlap.Takeoff = 1 + deltaC_Cf.TripleSlottedFlap.Takeoff * inputs.cf_c_TE;
    deltaClmax.TripleSlottedFlap.Takeoff  = 1.9 * cprime_c.TripleSlottedFlap.Takeoff*ModuleAssumptions.Effectiveness_TO;
    
    fields = fieldnames(deltaClmax);
    allTEdevices = struct;
    
    for idx = 1:numel(fields)
        %From Torenbeek  G-25 (uses quarter chord sweep! not hinge line)
        allTEdevices.((fields{idx})).Swf_S.Land = inputs.DeltaCLmaxTE.Land/(0.92*deltaClmax.((fields{idx})).Land*cosd(EqWing.Sweep(0.25)));
        %If we assume for the flaps (or slats) the same taper ratio as the wing, by simple geometric considerations we can approximate: 
        allTEdevices.((fields{idx})).Sprime_S.Land = (1+allTEdevices.(fields{idx}).Swf_S.Land*(cprime_c.(fields{idx}).Land-1));
        allTEdevices.((fields{idx})).CLalpha_flapped.Land = allTEdevices.(fields{idx}).Sprime_S.Land*inputs.CLalpha_clean.Land;
        allTEdevices.((fields{idx})).DeltaAlpha0Lift.Land = ModuleAssumptions.DeltaAlpha0Lift_Airfoil_L*allTEdevices.(fields{idx}).Swf_S.Land*cosd(EqWing.Sweep(0.25));
        allTEdevices.((fields{idx})).deltaClmax.Land = deltaClmax.(fields{idx}).Land;
        allTEdevices.((fields{idx})).cprime_c.Land = cprime_c.((fields{idx})).Land;
        allTEdevices.((fields{idx})).deltaC_Cf.Land = deltaC_Cf.(fields{idx}).Land;

            %From Torenbeek  G-25 (uses quarter chord sweep! not hinge line)
        allTEdevices.(fields{idx}).Swf_S.Takeoff = inputs.DeltaCLmaxTE.Takeoff/(0.92*deltaClmax.(fields{idx}).Takeoff*cosd(EqWing.Sweep(0.25)));
        %If we assume for the flaps (or slats) the same taper ratio as the wing, by simple geometric considerations we can approximate: 
        allTEdevices.(fields{idx}).Sprime_S.Takeoff = (1+allTEdevices.(fields{idx}).Swf_S.Takeoff*(cprime_c.(fields{idx}).Takeoff-1));
        allTEdevices.(fields{idx}).CLalpha_flapped.Takeoff = allTEdevices.(fields{idx}).Sprime_S.Takeoff*inputs.CLalpha_clean.Takeoff;
        allTEdevices.(fields{idx}).DeltaAlpha0Lift.Takeoff = ModuleAssumptions.DeltaAlpha0Lift_Airfoil_TO*allTEdevices.(fields{idx}).Swf_S.Takeoff*cosd(EqWing.Sweep(0.25));
        allTEdevices.(fields{idx}).deltaClmax.Takeoff = deltaClmax.(fields{idx}).Takeoff;
        allTEdevices.(fields{idx}).cprime_c.Takeoff = cprime_c.(fields{idx}).Takeoff;
        allTEdevices.(fields{idx}).deltaC_Cf.Takeoff = deltaC_Cf.(fields{idx}).Takeoff;
    end
end