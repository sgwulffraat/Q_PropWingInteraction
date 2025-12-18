function [allLEdevices] = analyzeLE(inputs, ModuleAssumptions, EqWing)
%POINT OF ATTENTION: As a kind of rule of thumb, we can say that TE devices are used to meet (almost) the (whole) target CLmax, while LE devices mainly (not only) provide a margin against stall.

    if exist('flap_deflection.mat','file')
        HLDdata = load('flap_deflection.mat');
    else
        error('ErrorTests:convertTest',...
            '-> "flap_deflection.mat" not found');
    end

    % For slot devices
    deltaC_Cf.Slot.Land = 0;
    deltaC_Cf.Slot.Takeoff = 0;
    cprime_c.Slot.Land = 1;
    cprime_c.Slot.Takeoff = 1;
    deltaClmax.Slot.Land    = 0.2*ModuleAssumptions.Effectiveness_L;
    deltaClmax.Slot.Takeoff     = 0.2 * ModuleAssumptions.Effectiveness_TO;
    
    % For flap devices - drooping nose
    deltaC_Cf.LeadingEdgeFlap.Land = 0;
    deltaC_Cf.LeadingEdgeFlap.Takeoff = 0;    
    cprime_c.LeadingEdgeFlap.Land = 1;
    cprime_c.LeadingEdgeFlap.Takeoff = 1;
    deltaClmax.LeadingEdgeFlap.Land         = 0.3*ModuleAssumptions.Effectiveness_L;
    deltaClmax.LeadingEdgeFlap.Takeoff      = 0.3 * ModuleAssumptions.Effectiveness_TO;
   
    % For kruger devices
    deltaC_Cf.KrugerFlap.Land = 0;
    deltaC_Cf.KrugerFlap.Takeoff = 0;
    cprime_c.KrugerFlap.Land = 1;
    cprime_c.KrugerFlap.Takeoff = 1;
    deltaClmax.KrugerFlap.Land         = 0.3*ModuleAssumptions.Effectiveness_L;
    deltaClmax.KrugerFlap.Takeoff         = 0.3 * ModuleAssumptions.Effectiveness_TO;
    
    % For slat devices %using line 4b from torenbeek fig g-7 since slats
    % extend very far (looking at pictures of e.g. a320)
    deltaC_Cf.Slat.Land    = interp1( HLDdata.hld_4b(:,1) , HLDdata.hld_4b(:,2) , ModuleAssumptions.Slat.Deflection_L );
    cprime_c.Slat.Land = 1 + deltaC_Cf.Slat.Land * inputs.cf_c_LE;
    deltaClmax.Slat.Land         = 0.4*cprime_c.Slat.Land*ModuleAssumptions.Effectiveness_L;
    
    deltaC_Cf.Slat.Takeoff    = interp1( HLDdata.hld_4b(:,1) , HLDdata.hld_4b(:,2) , ModuleAssumptions.Slat.Deflection_TO );
    cprime_c.Slat.Takeoff = 1 + deltaC_Cf.Slat.Takeoff * inputs.cf_c_LE;
    deltaClmax.Slat.Takeoff         = 0.4 *cprime_c.Slat.Takeoff * ModuleAssumptions.Effectiveness_TO;
    
    fields = fieldnames(deltaClmax);

    for idx = 1:numel(fields)
        %From Torenbeek  G-25 (uses quarter chord sweep! not hinge line)
        allLEdevices.(fields{idx}).Swf_S.Land = inputs.DeltaCLmaxLE.Land/(0.92*deltaClmax.(fields{idx}).Land*cosd(EqWing.Sweep(0.25)));
        %If we assume for the flaps (or slats) the same taper ratio as the wing, by simple geometric considerations we can approximate: 
        allLEdevices.(fields{idx}).Sprime_S.Land = (1+allLEdevices.(fields{idx}).Swf_S.Land*(cprime_c.(fields{idx}).Land-1));
        allLEdevices.(fields{idx}).CLalpha_flapped.Land = allLEdevices.(fields{idx}).Sprime_S.Land*inputs.CLalpha_clean.Land;
        allLEdevices.(fields{idx}).DeltaAlpha0Lift.Land = 0; %Generally ??0L associated to LE devices is neglected. 
        allLEdevices.(fields{idx}).deltaClmax.Land = deltaClmax.(fields{idx}).Land;
        allLEdevices.(fields{idx}).cprime_c.Land = cprime_c.(fields{idx}).Land;
        allLEdevices.(fields{idx}).deltaC_Cf.Land = deltaC_Cf.(fields{idx}).Land;

            %From Torenbeek  G-25 (uses quarter chord sweep! not hinge line)
        allLEdevices.(fields{idx}).Swf_S.Takeoff = inputs.DeltaCLmaxLE.Takeoff/(0.92*deltaClmax.(fields{idx}).Takeoff*cosd(EqWing.Sweep(0.25)));
        %If we assume for the flaps (or slats) the same taper ratio as the wing, by simple geometric considerations we can approximate: 
        allLEdevices.(fields{idx}).Sprime_S.Takeoff = (1+allLEdevices.(fields{idx}).Swf_S.Takeoff*(cprime_c.(fields{idx}).Takeoff-1));
        allLEdevices.(fields{idx}).CLalpha_flapped.Takeoff = allLEdevices.(fields{idx}).Sprime_S.Takeoff*inputs.CLalpha_clean.Takeoff;
        allLEdevices.(fields{idx}).DeltaAlpha0Lift.Takeoff = 0;% Generally ??0L associated to LE devices is neglected.  ModuleAssumptions.DeltaAlpha0Lift_Airfoil_TO*allLEdevices.(fields{i}).Swf_S.Takeoff*cosd(EqWing.sweep(0.25));
        allLEdevices.(fields{idx}).deltaClmax.Takeoff = deltaClmax.(fields{idx}).Takeoff;
        allLEdevices.(fields{idx}).cprime_c.Takeoff = cprime_c.(fields{idx}).Takeoff;
        allLEdevices.(fields{idx}).deltaC_Cf.Takeoff = deltaC_Cf.(fields{idx}).Takeoff;
    end
end