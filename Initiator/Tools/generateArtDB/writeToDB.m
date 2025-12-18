function writeToDB(obj,dbFile)
% Function to write results of a run of the Initiator to a database file.
% Input is in the form of a InitiatorController object and filename.
% 
% Author: Arne Slingerland (2014)

%%

LandingGear   = obj.Aircraft.findPart('LandingGear');
Fuselage      = obj.Aircraft.findPart('Fuselage');
Engines       = obj.Aircraft.findPart('Engine');
WeightResults = obj.getModuleResults('Class25WeightEstimation');
PerformanceResults = obj.getModuleResults('PerformanceEstimation');

Nwheels = 0;
for i=1:length(LandingGear)
    if strcmp(LandingGear{i}.Type, 'MainGear')
        Nwheels = Nwheels + (LandingGear{i}.NRows * LandingGear{i}.NWheelsPerRow);
    end
end

switch Fuselage.Type
    case 'Conventional'
        FuseHeight = Fuselage.Diameter;
    case 'StraightOval'
        FuseHeight = Fuselage.StraightOvalHeight;
%   case 'Oval'
%       FuseHeight = rawResults.Fuselage.
end

FileNameParts = strsplit(obj.XMLFile,{'-','.'});

dbData = struct;
dbData.ShortName         = FileNameParts{end-1};
dbData.Aircraft          = obj.Aircraft.Name;
dbData.CruiseMach        = obj.Aircraft.Requirements.CruiseMach;
dbData.PayloadMass       = WeightResults.HarmonicMission.PLM;
dbData.MTOM              = WeightResults.HarmonicMission.MTOM;
dbData.OEM               = WeightResults.OEM;
dbData.Range             = PerformanceResults.HarmonicRange;
dbData.FuseLength        = Fuselage.Length;
dbData.FuseHeight        = FuseHeight;
dbData.Nwheels           = Nwheels;
dbData.WingLoadingTO     = PerformanceResults.WS;
dbData.ThrustLoadingTO   = PerformanceResults.TW;
dbData.EngineCount       = length(Engines);
dbData.WingAspectRatio   = obj.Aircraft.ConfigurationParameters.WingAspectRatio;
dbData.CruiseAltitude    = obj.Aircraft.Requirements.Altitude;

if exist(dbFile, 'file')
    db = matfile(dbFile);   
    writeData = dbData;
    dbData = db.dbData;    
    dbData(end+1,1) = writeData;    
    db.Properties.Writable = true;    
    db.dbData = dbData;
else
    save(dbFile, 'dbData');
end
    

end