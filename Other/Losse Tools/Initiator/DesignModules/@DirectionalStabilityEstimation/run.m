%% Directional Stability Estimation

% Original module created by A. Hettema, see his MSc thesis for most information.
% Reviewed and modified by J.Y. Boersma (2016).

%% Comments

% Some notes on the modifications with the MSc thesis work are described first.
% Small descriptions of all settings used in this Module are given as well. 
% Some tips on modifications/checks are included for any user who suffers from 
% poor results out of this optimization.

% The original optimization did not function well and was turned off for convergence
% attempts. To make this module viable again, it was reviewed and updated where 
% deemed necessary. The major modifications are listed below. Minor tweaks to 
% make the module robust and consistent with the Initiator are ignored. Also, there
% is no 100% guarantee all bugs have been removed. At the time of writing this, the
% optimization still suffers from non-feasible results on an irregular basis. 

% - Changed optimization of tail area to optimization of tail mass+drag. This was the
%   major cause for the original poor results, as an increase in sweep had no penalty
%   in the optimization: the larger arm to the CoG simply let to a smaller tail. This
%   is changed to a Class 2 weight estimation of the tail weight, plus the addition
%   of skin friction drag using the Parasite Drag Estimation method. This is summed 
%   to the weight of the tail using the cruise lift/drag ratio.
% - Isolated planform definition given the optimization design vector X.
% - Isolated conversion from Initiator to Obert vertical tail planform in a function.
% - Replaced poor curve fitting of DATCOM and Obert graphs with interpolations in
%   a handful of digitised figures. Can be found in ./Tools/DigitisedFigures (trunk).
% - Linked airfoil sharpness to root airfoil of tail.
% - Linked location of sideforce to MAC of tail.
% - Feedback of design to Geometry Estimation and to Design Convergence, plus an
%   updated location of the horizontal tail for T-tail and cruciform configurations.

%   Remaining:
% - The Cn_beta goal value is valid, albeit a bit high (just a reference aircraft 
%   estimation using Mach number) but it is unsure if the Cn_beta value that is 
%   calculated should be for cruising or low speed conditions.
% - The OEI sizing (with rudder deflection) seems to be less sizing than it needs to be:
%   That is, the vertical tail area is consistently smaller than reference aircraft,
%   while the span is feasible.
% - There is a discontuinity between high and low aspect ratio (which is a common cause 
%   of error for gradient based optimization) in the AoA at CLmax calculations.
% - This module was made before the Inertia Estimation module, or the Control and
%   Stability Derivatives module. There is no guarantee they are consistent. One
%   simple addition would be the insertion of tensor Izz for the Dutch Roll check.
%   (if the Dutch Roll would be considered in the constraint vector)
% - Tri-jets (with an engine in the vertical tail) are not considered in this
%   module, which should be possible using classical methods.
% - One large problem is the size/length of the VTnonlincon function. It makes
%   debugging troublesome and a smaller script would be possible if code is not 
%   repeated as often is done currently.
% - Include the wave drag of the tail to the objective function. 


%% Tips and description of settings

% This module is sensitive to CoG, Wing and Engine placement. Make sure the inputs
%   represent a feasible design, or the optimization will not produce anything useful.
%   From personal experience, fuselage-mounted engines are very important! Be careful 
%   to check if there is a small dorsal fin needed in case of an aerodynamically shaped
%   leading edge. The Initiator will only include a straight edge, so smooth leading
%   edge curvature can be imitated with an appropriately sized dorsal fin. 
% The root airfoil used will influence the calculations involving airfoil sharpness. 
%   These involve the CLmax method for higher-aspect ratio tails.
%
% ReTransition
%   Reynolds number at which boundary layer transition occurs. Used over the entire
%   Initiator, but increasing it might put more emphasis on tail weight than on drag.
% minimumSideslip
%   Minimum side slip that should be achieved during OEI conditions, in degrees.
% maximumRudderDeflection
%   Maximum rudder deflection angle, in degrees. Will relax the OEI and CW constraints!
% CLmaxLEtype
%   'Smooth' or 'Rough' leading edge for CLmax determination.

% Rudder configuration settings: Should be fixed by design requirement, but at this time
% the initiator has no method of sizing control surfaces.
%
%     rudderChordCoeff
%       Fraction of MAC chord in use by the rudder.
%     rudderSpanCoeff           
%       Fraction of span in use by rudder.
%     rudderHeightCoeff
%       Vertical distance of rudder root to root, fraction of span

% Additional control surfaces: Same comment as with the rudder: should be fixed by design.
%
%     flapSpanCoeff
%       Fraction of wing span covered by flaps.
%     aileronSpanCoeff
%       Fraction of wing span covered by ailerons.
%     aileronChordCoeff
%       Fraction of wing MAC chord in covered by ailerons
%     aileronYpositionCoeff
%       Horizontal distance of aileron root to wing root, fraction of wing span.
%       NOTE: NOT FRACTION OF SEMI-SPAN!

% Flap deflection, slat deflection and angle of attack for take-off, cruise and landing, all in degrees.
%
% flapAngleTakeOff
% slatAngleTakeOff
% AoATakeOff
% flapAngleCruise
% slatAngleCruise
% AoACruise
% flapAngleLanding
% slatAngleLanding
% AoALanding

function run(obj)

%% Check for feasibility of optimization
RunOptimization = false;
Fuselage = obj.Aircraft.findPart('Fuselage');
Engines = obj.Aircraft.findPart('Engine',true);
MainWing = obj.Aircraft.findPart('MainWing');

% Check aircraft type
types = {'Conventional','Bizjet','ThreeSurface','Canard'};
if ismember(obj.Aircraft.Type,types);
    RunOptimization = true;
else
    warning('Vertical tail optimization not build for %s aircraft',obj.Aircraft.Type)
end

% Check for tri-jet configuration
for i = 1:length(Engines)
    if strcmpi(Engines{i}.Location,'Vertical Stabiliser');
        obj.showMessage('Engine on vertical stabiliser was found, optimization will not run.')
        RunOptimization = false;
    end
end


%% If decision is made, produce results

if RunOptimization
    ATM = Atmosphere(obj.Aircraft.Requirements.Altitude);
    V = ATM.SpeedOfSound*obj.Aircraft.Requirements.CruiseMach;
    Re = (ATM.Density*V*Fuselage.Length)/ATM.DynamicViscosity;
    if Re > 5*10^8
        obj.showMessage('Datcom figure 5.2.3.1-8 is not valid for Reynolds fuselage > 500 million.')
    end
    
    % Run optimization
    Tail = obj.VToptimization;

    % Write results
    obj.Results.Tail = Tail;

    % Write module inputs for Geometry Estimation
    [MAC,MACx] = MainWing.meanAeroChord;
    armLength = Fuselage.Length-MACx(1)+MAC/4; % definition used in G.E.

    MI.VTVolumeCoeff = Tail.Area*armLength/(MainWing.Span*obj.Aircraft.Reference.Area);
    MI.VTTAspectRatio = Tail.AR;
    MI.VTTTaper = Tail.Tapers;
    MI.VTAspectRatio = Tail.AR;
    MI.VTTaper = Tail.Tapers;
    MI.VTSweep = Tail.SweepsLE;
    obj.Controller.writeModuleInput('GeometryEstimation',MI);
end

run@DesignModule(obj);
end
