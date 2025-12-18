function handle = plotPayloadRange(obj, masses, results)

handle = obj.Controller.getFigure(50);
set(handle,'Name','Payload-Range diagram')
cla
% harmonic mission
OEM = masses.Harmonic.OEM;
harmRange = results.Harmonic.Range.Standard;
mTOM = masses.Harmonic.ZFM + masses.Harmonic.FM;
plot(harmRange,OEM/1e3,'ro')
hold on
plot(harmRange,(OEM+masses.Harmonic.PLM)/1e3,'rs')
h1 = plot(harmRange,mTOM/1e3,'rx');
% ferry and maxfuel mission
maxFuelRange = results.MaxFuel.Range.Standard;

plot(maxFuelRange,OEM/1e3,'co')
plot(maxFuelRange,(OEM+masses.MaxFuel.PLM)/1e3,'cs')
h2 = plot(maxFuelRange,(masses.MaxFuel.ZFM + masses.MaxFuel.FM)/1e3,'cx');

ferryRange = results.Ferry.Range.Standard;
plot(ferryRange,OEM/1e3,'go')
h3 = plot(ferryRange,(masses.Ferry.ZFM + masses.Ferry.FM)/1e3,'gx');

OEMline(1,1) = 0;
OEMline(1,2) = OEM/1e3;
OEMline(2,1) = harmRange;
OEMline(2,2) = OEM/1e3;
OEMline(3,1) = maxFuelRange;
OEMline(3,2) = OEM/1e3;
OEMline(4,1) = ferryRange;
OEMline(4,2) = OEM/1e3;

PayloadLine(1,1) = 0;
PayloadLine(1,2) = (OEM+masses.Harmonic.PLM)/1e3;
PayloadLine(2,1) = harmRange;
PayloadLine(2,2) = (OEM+masses.Harmonic.PLM)/1e3;
PayloadLine(3,1) = maxFuelRange;
PayloadLine(3,2) = (OEM+masses.MaxFuel.PLM)/1e3;
PayloadLine(4,1) = ferryRange;
PayloadLine(4,2) = OEM/1e3;

ReserveLine(1,1) = 0;
ReserveLine(1,2) = (OEM+masses.Harmonic.PLM+masses.Harmonic.ResFM)/1e3;
ReserveLine(2,1) = harmRange;
ReserveLine(2,2) = (OEM+masses.Harmonic.PLM+masses.Harmonic.ResFM)/1e3;
ReserveLine(3,1) = maxFuelRange;
ReserveLine(3,2) = (OEM+masses.MaxFuel.PLM+masses.MaxFuel.ResFM)/1e3;
ReserveLine(4,1) = ferryRange;
ReserveLine(4,2) = (OEM+masses.Ferry.ResFM)/1e3;

TOMline(1,1) = 0;
TOMline(1,2) = (OEM+masses.Harmonic.PLM+masses.Harmonic.ResFM)/1e3;
TOMline(2,1) = harmRange;
TOMline(2,2) = mTOM/1e3;
TOMline(3,1) = maxFuelRange;
TOMline(3,2) = (masses.MaxFuel.ZFM + masses.MaxFuel.FM)/1e3;
TOMline(4,1) = ferryRange;
TOMline(4,2) = (masses.Ferry.ZFM + masses.Ferry.FM)/1e3;


for i =1:length(results.InputMissions)
    if ~strcmp(obj.Aircraft.MissionRequirements.Mission{i}.Name,obj.Aircraft.MissionRequirements.HarmSameInputMission)
        plot(obj.Aircraft.MissionRequirements.Mission{i}.Range,OEM/1e3,'bo');
        plot(obj.Aircraft.MissionRequirements.Mission{i}.Range,(OEM+masses.InputMissions{i}.PLM)/1e3,'bs');
        h4 = plot(obj.Aircraft.MissionRequirements.Mission{i}.Range,(masses.InputMissions{i}.ZFM+masses.InputMissions{i}.FM)/1e3,'bx');
    end
end

h5 = plot(OEMline(:,1),OEMline(:,2),'k-.');
h6 = plot(PayloadLine(:,1),PayloadLine(:,2),'k--');
h7 = plot(ReserveLine(:,1),ReserveLine(:,2),'k:');
h8 = plot(TOMline(:,1),TOMline(:,2),'k-');
% yl = ylim;
% ylim([0 yl(2)]);
title('Mission Analysis: Payload - Range')
xlabel('Range [km]')
ylabel('Aircraft mass [t]')

if ~strcmp(obj.Aircraft.MissionRequirements.Mission{i}.Name,obj.Aircraft.MissionRequirements.HarmSameInputMission)
    legend([h1 h2 h3 h4 h5 h6 h7 h8],{'Harmonic Mission','Max Fuel Mission','Ferry Mission','Input Missions','OEM','Payload','Reserve Fuel','TOM'},'Location','SouthWest')
else
    legend([h1 h2 h3 h5 h6 h7 h8],{'Harmonic Mission','Max Fuel Mission','Ferry Mission','OEM','Payload','Reserve Fuel','TOM'},'Location','SouthWest')
end

end