function [tapers,sweepsLE,dihedrals,rootChord,tipChord] = makeSectional(obj,wingTaper,wingSweepLE,wingDihedral,wingSpan,wingArea,Kink)
% Produces sectional wing definition from equivalent wing definition

% Equivalent wing properties
if isfield(obj.ModuleInput,'WingRootChord')
    rootChord = obj.ModuleInput.WingRootChord;
else
    rootChord = 2*wingArea/(wingSpan*(1+wingTaper));
end
% tip chord of the equivalent wing wich is equal to the true wing - ESDU 76003
tipChord = rootChord * wingTaper;

%% Determine the true root and kink chords from the equivalent straight wing
% LE is assumed straight as only then does the equivalent straight wing represent the kinked wing - ESDU 76003

if Kink
    
    if ~obj.Aircraft.findPart('MainWing').Symmetric
        error('Unsymmetrical wings can not be kinked yet, please update kink method for unsymmetrical wings')
    end

    % sweep of the inboard TE must be an input in order to design the wing
    TEinboardSweep = obj.Aircraft.ConfigurationParameters.TEinboardSweep;
    
    % geometrical distances at the kink chord
    KinkLE = Kink*wingSpan/2*tand(wingSweepLE);
    KinkTE = Kink*wingSpan/2*tand(TEinboardSweep);
    
    % centerline root chord of true wing based on tip chord of equivalent wing, kink location and offsets due to sweep and reference area
    rootChord = (wingArea + (KinkLE-KinkTE)*(wingSpan/2*Kink) + (KinkLE-KinkTE-tipChord)*(wingSpan/2*(1-Kink)))/...
        (wingSpan*Kink + wingSpan/2*(1-Kink));
    
    % kink chord that correlates to the calculated root chord
    kinkChord = rootChord-KinkLE+KinkTE;
        
    % true tapers of the wing sections
    tapers = [kinkChord/rootChord tipChord/kinkChord];
    % straight LE so sweep and dihedral are constant
    sweepsLE = ones(1,2) * wingSweepLE;
    dihedrals = ones(1,2) * wingDihedral;
    
else
    % straight wing thus parameters are equal to equivalent wing

    sweepsLE = wingSweepLE;
    tapers = wingTaper;
    dihedrals = wingDihedral;

end

end