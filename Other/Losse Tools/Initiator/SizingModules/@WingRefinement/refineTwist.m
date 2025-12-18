function refineTwist(obj,CLtotal)
% Very coarse method to place all airfoils under a new twist angle.
% This is done to prevent AVL from rotating the freestream when asked
% for the cruise CL. In theory, when asked for cruise CL, AVL should
% not have to modify the angle of attack (or pitch angle) of the aircraft.
% If AVL rotates the freestream, the actual planform (with sweep and dihedral)
% of the obtained solution is different from the designed planform.
% Twisting the sections to reach CL = CLcruise at AoA = AoAcruise will
% prevent this inconsistency.

% J.Y. Boersma (2016)
% ----------------------------------------------------------------------

% SpanEff = obj.Controller.getSetting('SpanEfficiencyEstimate_Clean');
MainWings = obj.Aircraft.findPart('MainWing',true);
CL = CLtotal/length(MainWings);
AoACruise = obj.Controller.getSetting('AoACruise'); %[deg]
Mach = obj.Aircraft.Requirements.CruiseMach;

for i = 1:length(MainWings)
    Wing = MainWings{1};
    fprintf('Starting twist refinement of "%s".\n',Wing.Name);
   
    Gap = inf;
    while abs(Gap) > 0.1;
        % Run AVL to obtain AoA of current wing to reach CL.
        AVL = runAVL(obj,Wing,CL,Mach);
                
        % AVL returns the angle of attack of the wing compared to freestream.
        % Fuselage orientation (AoACruise setting) has to be subtracted to 
        % obtain orientation of wing sections compared to fuselage reference frame.
        Gap = AVL.Alpha-AoACruise;
        
        % Set twists of wing
        Wing.Twists = Wing.Twists + repmat(Gap,1,length(Wing.Twists));
        fprintf(' Mean twists of "%s" set to %.3f deg.\n',Wing.Name,mean(Wing.Twists));
    end
    
end

end