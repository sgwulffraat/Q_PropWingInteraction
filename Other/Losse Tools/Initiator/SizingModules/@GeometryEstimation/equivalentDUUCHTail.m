function [equivalentHorizontal] = equivalentDUUCHTail(obj)
    Engines = obj.Aircraft.findPart('Engine',true);
    MainWing = obj.Aircraft.findPart('MainWing');
    
    equivalentHorizontal = Wing('Horizontal Stabiliser',obj.Controller);
    Duct            = Engines{1}.Nacelle;                                   % [-]       Duct object
    Revprop = getRevProperties(Duct);
    equivalentHorizontal.Span = 2*Duct.Diameter;
    equivalentHorizontal.Area = 2*Revprop.Sproj;
    equivalentHorizontal.Type = 'HorizontalTail';
    
    airfoil = obj.ModuleInput.DefaultAirfoil;
    sections = Airfoil.empty;
    HTTaper = 0.5;
    
    for i = 1:2
        sections(i) = Airfoil(obj.Controller,airfoil);
        sections(i).TcRatio = 0.1;
    end
    equivalentHorizontal.Sections = sections; % Has to be defined first!

    % Sectional properties
    equivalentHorizontal.Sections = sections; % Has to be defined first!
    equivalentHorizontal.RootChord =  2*equivalentHorizontal.Area / (equivalentHorizontal.Span*(1 + HTTaper));
    equivalentHorizontal.SweepsLE = 35;
    equivalentHorizontal.Tapers = HTTaper;
    equivalentHorizontal.SectionPositions = [0 1];
    equivalentHorizontal.Dihedrals = 0;
    equivalentHorizontal.SparPositions = [0.1 0.65];
    equivalentHorizontal.FuelTank.HasTank = false;

    while any(equivalentHorizontal.Sweeps(0.25) < 0)
        equivalentHorizontal.SweepsLE = equivalentHorizontal.SweepsLE+1;
    end
    equivalentHorizontal.getGeometry;
    equivalentHorizontal.Position = [(equivalentHorizontal.Position(1) + Engines{1}.Position(1)) equivalentHorizontal.Position() equivalentHorizontal.Position(3)];
    equivalentHorizontal.Controls = cell(1);
    equivalentHorizontal.Controls{1} = 'elevator';
end