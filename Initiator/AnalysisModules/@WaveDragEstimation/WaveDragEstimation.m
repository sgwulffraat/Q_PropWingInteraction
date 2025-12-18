classdef WaveDragEstimation < AnalysisModule
    %Wave drag estimation
    methods
        function obj = WaveDragEstimation(controllerHandle)
            obj = obj@AnalysisModule(controllerHandle);
        end
    end
    methods (Static)
        [M_div,CDw_div]=FindMdd(M,CDw,dCDwdM_ref,deltaCDw_ref);
        [M_div]=TorenbeekMdd(airfoil_type,TcRatio_avg,Sweep05,Cl,wing2D3D);
        [airfoil_type]=airfoil_type_check(Wing,obj);
        [out3D]=ESDUcorrelations(in2D,Lambda_000,Lambda_025,Lambda_050,tc,AR,X_Rc,M_od2d,WingLocation,corr);
        [intMatrix, intSurface] = SurfaceIntersection(surface1,surface2)
        [vertices,faces]=getfaces(x,y,z)
        SaveSurfaces(obj)
        [Left,Right]=SeparateFilterSurface(CurrentPart)
        
        Surface=CalculateIntersection(MainSurface,Surface,obj)
        [AreaDist,GeometryInt,IntCoord]=ADFuselage(obj)
        [AreaDist,GeometryInt,IntCoord]=ADVerticalTail(obj)
        [AreaDist,GeometryInt,IntCoord]=ADHorizontalTail(obj)
        [AreaDist,GeometryInt,IntCoord]=ADCanard(obj)
        [AreaDist,GeometryInt,IntCoord]=ADEngines(obj)
        [AreaDist,GeomEst]=ADPylonEst(obj)
        [AreaDist]=ADFuselageFairingEst(obj,AreaDistFus)
        [Xi_array,area]=AreaDistribution(surface_array,x_sections,orientation)
        [AreaDist,xs] = ADnew(obj,part);
    end
end

