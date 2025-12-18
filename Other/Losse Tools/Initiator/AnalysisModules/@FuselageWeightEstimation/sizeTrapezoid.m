function Thickness = sizeTrapezoid(obj, Loadcases, Thickness)
%SIZETRAPEZOID Size the trapezoidal structure

    % Assign local varibles of commonly used variables
    FuselagePart = obj.Aircraft.findPart('Fuselage');
    Sections = obj.Sections;
    hasTrapezoid = any([strcmp(FuselagePart.Type,'Oval') strcmp(FuselagePart.Type,'StraightOval')]);

    % Used for the unitization part, which is disabled in this version
    NCycles = obj.Aircraft.Requirements.NumberOfFlights;

    %% Material of the trapezoid
    FacingMaterial = obj.FacingMaterial;
    CoreMaterial = obj.CoreMaterial;
    
    %% Panel type setting
    pantypefloor = obj.Controller.getSetting('PanelTypeFloor');
    pantypeceiling = obj.Controller.getSetting('PanelTypeCeiling');
    pantypewall= obj.Controller.getSetting('PanelTypeWall');
    if isnan(pantypefloor)
        pantypefloor = 'sandwich';
    end
    if isnan(pantypeceiling)
        pantypeceiling = 'sandwich';
    end
    if isnan(pantypewall)
        pantypewall = 'sandwich';
    end

    %% Size the trapezoid
    CeilingLength = obj.AvgValues(Sections.w2*2);
    FloorLength = obj.AvgValues(Sections.w*2);
    WallLength = sqrt(obj.AvgValues(Sections.w-Sections.w2).^2+obj.AvgValues(Sections.h2).^2);

    if hasTrapezoid
        [tf_f, tc_f, W_f, Ef_f]   = obj.sizeBeam(Thickness.Floor.Facings,Thickness.Floor.Core,FacingMaterial,CoreMaterial,Loadcases.Floor.Long.Lineload,...
            Loadcases.Floor.Lat.Lineload,Loadcases.Floor.Shear.Shearflow,  FloorLength,  Loadcases.Floor.Trans.Lineload,...
            NCycles,obj.ModuleInput.TrapezoidalEffectiveLength, obj.ModuleInput.FuselageFrameSpacing,pantypefloor, true(1));    
        Thickness.Floor.Facings = tf_f;
        Thickness.Floor.Core = tc_f;
        [tf_c, tc_c, W_c, Ef_c] = obj.sizeBeam(Thickness.Ceiling.Facings,Thickness.Ceiling.Core,FacingMaterial,CoreMaterial,Loadcases.Ceiling.Long.Lineload,...
            Loadcases.Ceiling.Lat.Lineload,Loadcases.Ceiling.Shear.Shearflow,CeilingLength, Loadcases.Ceiling.Trans.Lineload,...
            NCycles,obj.ModuleInput.TrapezoidalEffectiveLength, obj.ModuleInput.FuselageFrameSpacing,pantypeceiling, false(1));
        Thickness.Ceiling.Facings = tf_c;
        Thickness.Ceiling.Core = tc_c;
        [tf_w, tc_w, W_w, Ef_w]    = obj.sizeBeam(Thickness.Wall.Facings,Thickness.Wall.Core,FacingMaterial,CoreMaterial,Loadcases.Wall.Long.Lineload,...
            Loadcases.Wall.Lat.Lineload,Loadcases.Wall.Shear.Shearflow,   WallLength,   Loadcases.Wall.Trans.Lineload,...
            NCycles,obj.ModuleInput.TrapezoidalEffectiveLength, obj.ModuleInput.FuselageFrameSpacing,pantypewall, false(1));
        Thickness.Wall.Facings = tf_w;
        Thickness.Wall.Core = tc_w;
        
        Thickness.Composite.FaceModulus = [Ef_f, Ef_c, Ef_w];
        Thickness.Composite.BeamWeight = [W_f, W_c, W_w];
    else
        [tf_f, tc_f, W_f, Ef_f] = obj.sizeBeam(Thickness.Floor.Facings,Thickness.Floor.Core,FacingMaterial,CoreMaterial,Loadcases.Floor.Long.Lineload,...
            Loadcases.Floor.Lat.Lineload,Loadcases.Floor.Shear.Shearflow,  FloorLength,  Loadcases.Floor.Trans.Lineload,...
            NCycles,obj.ModuleInput.TrapezoidalEffectiveLength, obj.ModuleInput.FuselageFrameSpacing,pantypefloor, true(1));
        Thickness.Floor.Facings = tf_f;
        Thickness.Floor.Core = tc_f;
        
        Thickness.Composite.FaceModulus(:,1) = Ef_f;
        Thickness.Composite.BeamWeight(:,1) = W_f;
    end
    
end