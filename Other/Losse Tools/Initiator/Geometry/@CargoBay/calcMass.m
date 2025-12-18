function [TotalMass,CG] = calcMass(obj)
%CALCMASS Calulates the mass and CG of the cargobay

switch obj.CargoType.Type
    case 'ULD'
        CGs = obj.CGs;
        MomentAboutX = sum(obj.CargoType.ULDData.MassFull*CGs(:,1));
        MomentAboutY = sum(obj.CargoType.ULDData.MassFull*CGs(:,2));
        MomentAboutZ = sum(obj.CargoType.ULDData.MassFull*CGs(:,3));
        N = size(obj.Locations,1);
        TotalMass = N*obj.CargoType.ULDData.MassFull;
        CG = [MomentAboutX MomentAboutY MomentAboutZ]/TotalMass;
    case 'Bulk'
        density = obj.Controller.getSetting('CargoDensity');
        TotalMass = obj.BulkVolume*density;

        CG = [mean(obj.Surface.X(1,:)) mean(mean(obj.Surface.Y)) mean(mean(obj.Surface.Z))];      
    otherwise
        error('Unknown cargo type!');
end
end