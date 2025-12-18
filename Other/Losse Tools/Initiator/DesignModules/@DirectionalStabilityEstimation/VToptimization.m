function Tail = VToptimization(obj)
% Fmincon optimization for vertical tail area, span, taper and sweep

% Modifying the excel file will be automatically tracked and incorporated.
obj.renewDigitisedFigures;

%% Importing parts from the Initiator geometry
MainWing = obj.Aircraft.findPart('MainWing');
VT = obj.Aircraft.findPart('VerticalTail');
HT = obj.Aircraft.findPart('HorizontalTail');
Fuselage = obj.Aircraft.findPart('Fuselage');
WeightResults = obj.Controller.getModuleResults(obj.Aircraft.WeightMethod);

% Store into inputs struct
Inputs.MTOM = WeightResults.HarmonicMission.MTOM;
Inputs.Mass0 = WeightResults.Parts.VerticalStabiliser.Mass;
Inputs.DragModule = obj.Controller.getModuleHandle('DragModule');
Inputs.MassCruise = sqrt(WeightResults.HarmonicMission.MTOM^2*(1-WeightResults.HarmonicMission.FFMission));
Inputs.HTrootChord = HT.RootChord;

% Store some properties in a struct for simplicity. These include fields
% that are not altered by the optimization but are needed for calculations.
[MAC,MACx] = MainWing.meanAeroChord;
HTmac = HT.meanAeroChord;
Inputs.MainWing_MAC_QC = MACx(1)+MAC/4;
Inputs.HTmac = HTmac;
Inputs.HTarmLength = HT.Position(1)+HTmac/4 - Inputs.MainWing_MAC_QC;
Inputs.RootTC = VT.Sections(1).TcRatio;
Inputs.CenterAirfoil = Fuselage.CenterAirfoil;
Inputs.TcRatio = mean(VT.TcRatios);
AirfoilShared = VT.Sections(1).Shared;
[~,index] = max(AirfoilShared(:,4));
Inputs.maxThickness = AirfoilShared(index,1);
Inputs.Sharpness = obj.getAirfoilSharpness(AirfoilShared);

% Trailing edge is used as position, as it stays constant throughout the optimization.
Inputs.Position = VT.Position;
Inputs.Position(1) = Inputs.Position(1) + VT.RootChord;

% Convert vertical tail planform to Obert definition
[Tail,Inputs] = obj.VTconvert([VT.Span, VT.Area, VT.SweepsLE(1), VT.Tapers],Inputs,true);

%% Optimization for minimum vertical tail mass
% The vertical tail parameters that are optimized:
% x = [span, aspect ratio, sweep, taper]

% Normalization vector
Inputs.xNorm = [Tail.Span, Tail.Area, Tail.SweepsLE(1), Tail.Tapers];

% Limits and initial values:
minSweep = max(20,1.05*MainWing.SweepsLE(end)); % 5% sweep safety factor, minimum of 20
lb = [0.5,0.5,minSweep/Inputs.xNorm(3),0.2/Inputs.xNorm(4)];
ub = [3,  3,  80/Inputs.xNorm(3),      1/Inputs.xNorm(4)];
x0 = ones(1,4);

% Intermediate plotting function
IterPlot = @(x,optimValues,state)VTplot(x,optimValues,state,Inputs);

% Optimization options
options = optimoptions(@fmincon,'PlotFcns',IterPlot,'Display','notify-detailed','Algorithm','interior-point', ...
    'TolCon',1e-2,'TolFun',1e-3,'TolX',1e-2');%,'DiffMaxChange',0.1,'DiffMaxChange',0.01);
% fmincon algorithms: interior-point, trust-region-reflective, sqp, active-set

% Optimization
[y,~,flag] = fmincon(@(x) obj.VTobjective(x,Inputs),x0,[],[],[],[],lb,ub, @(x)VTnonlincon(obj,x,Inputs), options);

% Error flags
if flag == -1
    warning('DirectionalStabilityEstimation:flag','In the vertical tail optimization, fmincon was stopped by an output function or plot function');
elseif flag == -2
    warning('DirectionalStabilityEstimation:flag','No feasible point was found for the vertical tail optimization');
end

[normalizedMass,DragMass] = obj.VTobjective(y,Inputs);
MassFinal = normalizedMass*Inputs.Mass0;

obj.showMessage(sprintf('Optimized VT mass from %.2f to %.2f kg.',Inputs.Mass0,MassFinal-DragMass))


%% Final results

% Dimensionalize
Y = y.*Inputs.xNorm;

% Convert to Initiator definition
Tail = obj.VTconvert(Y,Inputs,false);

% Convert position back from TE to LE of root
Tail.Position(1) = Tail.Position(1)-Tail.RootChord;

% Update vertical tail properties
fields = {'Span','Area','RootChord','SweepsLE','Tapers','Position'};
for i = 1:length(fields)
    VT.(fields{i}) = Tail.(fields{i});
end

% Update horizontal tail position (needed for T-tails and Cruciform)
GeometryEstimation.positionHorizontalTail(obj);

end

function stop = VTplot(x,optimValues,state,Inputs)
stop = false;

% It might be possible to include the dorsal fin if the obj is also
% given as input to this function. If that works, the VTplanform
% function can also just be a normal Method, not a Static Method.

% Denormalize design vector
X = x.*Inputs.xNorm;
% Make tail planform
Tail = DirectionalStabilityEstimation.VTplanform(X,Inputs);
% Get outline for plotting
x = Tail.Outline(:,1);
z = Tail.Outline(:,2);
    
    switch state
        case 'iter' 
            if optimValues.iteration == 0 
                plot(x,z,'b--','linewidth',2);
                title('Vertical Tail Optimization')
                axis equal
                hold on
            else
                plot(x,z,'r');
            end
        case 'done'
            plot(x,z,'k','linewidth',2);
            hold off
    end
end
