function run(obj)
%Run method of the CleanCLmax module

[Input] = obj.CLmaxInput;                                                   % Creates Input structure and airfoil list

%% Creates spanwise section CLmax with ESDU method
[Clmax_dist,YClmax,Cla_mainsections] = obj.Clmax_spanwise(Input);
%% Determine initial three dimensional lift coefficient with the method of Raymer
if length(Input.Wing.Tapers)>1
    Taper = mean(Input.Wing.Tapers);
else
    Taper = Input.Wing.Tapers;
end
semispan = Input.Reference(3)/2;
Ymgc = (semispan/6)*(1+2*Taper)/(1+Taper);
Clmean = Clmax_dist(1) + (2*Ymgc/semispan)*(Clmax_dist(end)-Clmax_dist(1));
CLmax0 = 0.9*Clmean;
CL_AOA = CLmax0*cosd(Input.Surface.SweepQC(1));                            % This sweep correction is part of the Raymers correction.
% So its not an additional sweep transformation as per the simple sweep theory.
% Speeds up the spanloading method if the 2D Clmax has an outlier
if CL_AOA >= min(Clmax_dist)  || CL_AOA < 0.6*min(Clmax_dist)
    CL_AOA = 0.8*min(Clmax_dist);
end
%% Get initial AOA for AVL
AOA = obj.getAlpha(Input,CL_AOA,Cla_mainsections);                       % Runs AVL at CL_AOA to obtain initial AOA
% Angle_check = AOA + Input.Wing.Orientation(2);
% if Angle_check <=-2
%     AOA = 2;                                                               % Random angle of attack value to initiate the spanloading method
% end

%% DATCOM spanloading method
tol = Input.tol;                                                           % Stall tolerance, higher values of this allows more parts of the wing to stall

nIter = 0;
wingIsStalled = false;
while true
    nIter = nIter + 1;
    [Yle_wing,Spanloading] = obj.AVLspanloading(Input,Cla_mainsections,AOA);
    Scalefunc = 1/(max(Yle_wing)-min(Yle_wing));
    Ynorm= ((Yle_wing - min(Yle_wing)) .* Scalefunc)';

    if length(Clmax_dist) ~= length(Ynorm)
        Clmax_dist= interp1(YClmax,Clmax_dist,Ynorm,'linear');
    end

    difference = (Clmax_dist - Spanloading);
    cl_matrix(nIter,:) = Spanloading;
    AOAs(nIter) = AOA;
    
    stallIdx = difference < 1e-3;
    
    if any(stallIdx) && ~wingIsStalled
        wingIsStalled = true;
        stallEta = Ynorm(find(stallIdx, 1));
    end
    
    minDiff(nIter) = min(difference(difference > 0));
    if sum(stallIdx) > tol
        break
    end
    
    if nIter == 1
        % Estimate next AoA based on section CLa (using highest to avoid overshooting)
        AOA = AOA + rad2deg(minDiff / max(Cla_mainsections));
    else
        AOA = interp1(minDiff, AOAs, 0, 'linear', 'extrap');
    end
end


%% Integrate spanloading at stall to obtain wing CLmax
chord_loc = Input.Wing.SectionPositions;                                   % Spanwise position of given number of sections
chordss = Input.Wing.getChords;                                            % Obtain chords at given section positions
chords_interp = interp1(chord_loc,chordss,Ynorm,'linear');                 % Obtain the chords at every spanwise location
Yint = chords_interp.* Spanloading ;                                       % Multiply every spanwise station lift with corresponding chord

semiarea = Input.Reference(1)/2;                                           % Semi wing area
CLmax =(semispan/semiarea)*trapz(Ynorm,Yint);                              % Maximum wing lift coefficient scaled for span/area and chord
Astall_wing = AOA + Input.Wing.Orientation(2);                              % Wing stall angle
Astall_aircraft = AOA;                                                     % Aircraft stall angle
%% Fuselage
[CLmax_wf] = obj.FuselageCorrection(Input,CLmax);
%% Write module results
obj.Results.CLmax_wing = CLmax;
obj.Results.CLmax_wingfuselage =CLmax_wf;
obj.Results.Astall_wing =Astall_wing;
obj.Results.Astall_aircraft =Astall_aircraft;
obj.Results.Cla_mainsections =Cla_mainsections;

obj.Results.stallEta = stallEta;
obj.Results.CLmax = CLmax_wf;  % For module compatibility

run@AnalysisModule(obj);


end




