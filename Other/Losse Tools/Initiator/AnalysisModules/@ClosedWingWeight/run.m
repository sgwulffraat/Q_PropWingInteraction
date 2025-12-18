function run(obj)
%RUN Run method of the ClosedWingWeight module

%% Main wing weight estimation

in.moduleInput = obj.ModuleInput;

if ~isempty(obj.ModuleInput) && isfield(obj.ModuleInput,'WeightResults')
    in.weightResults = obj.ModuleInput.WeightResults;
else
    in.weightResults = obj.Controller.getModuleResults('Class2WeightEstimation');
    in.weightResults.Total = in.weightResults.HarmonicMission;
end

WingPart = obj.Aircraft.findPart('MainWing',true);
in.Engines = obj.Aircraft.findPart('Engine',true);

ATM = Atmosphere(obj.Aircraft.Requirements.Altitude);
in.airDensity = ATM.Density;
in.cruiseSpeed = obj.Aircraft.Requirements.CruiseSpeed;
in.mach = obj.Aircraft.Requirements.CruiseMach;

in.Reference = obj.Aircraft.Reference;

if isa(WingPart{1},'BoxWing')
    in.closedWing = 1;
    in.Components = cell(1,3);
    order = {'FrontWing','MainWingConnector','RearWing'};
    Names = cell(1,3);
    [~,~,~,Components] = WingPart{1}.getGeometry;
    for i = 1:length(Components);
        Names{i} = removeSpaces(Components{i}.Name);
    end
    for i = 1:length(Components);
        in.Components{i} = Components{strcmpi(order{i},Names)};
    end
    in.RearWingPosition = obj.Controller.getSetting('RearWingPosition');
    if strcmp(in.RearWingPosition,'VerticalTail')
       VerticalTails =  obj.Aircraft.findPart('VerticalTail',true);
       for i = 1:length(VerticalTails)
           if VerticalTails{i}.Position(2) >= 0
               in.VerticalTail = VerticalTails{i};
               break
           end            
       end
    end
else
    in.closedWing = 0;
    in.Components = WingPart{1};
end

id = ClosedWingWeight.createInput(obj,in);
output = ClosedWingWeight.runClosedWingWeight(id);
for i = 1:length(in.Components)
    obj.Results.(removeSpaces(in.Components{i}.Name)).Mass = output(i);
end

run@AnalysisModule(obj);

end