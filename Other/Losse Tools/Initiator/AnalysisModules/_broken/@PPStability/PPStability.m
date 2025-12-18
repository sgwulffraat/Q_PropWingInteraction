classdef PPStability < AnalysisModule
%INDUCEDDRAG calculation of induced drag, specific for PrandtlPlane

    methods 
        function obj = PPStability(controllerHandle)
              obj = obj@AnalysisModule(controllerHandle);
        end
        AVLInput(obj,Aircraft,Altitude,CanardIncidence,Dir,FileName,GroundEffect,Input,Mach,RearIncidence,WingIncidence,FileId)
        [OutputFile] = AVLRun(obj,Aero,Aircraft,AOA,CL,Dir,Elevator,FileName,Flap,OutputFormat,Slat,TrimCase)
        [Input,airfoilList,controlList] = createInput(obj,Dir)
        WriteAirfoils(obj,airfoilList,Aircraft,Dir)
        [DERDA] = DownwashGradient(obj,Dir,Aircraft,Aero)
        [Aircraft,Aero,Dir] = DependentVariables(obj,Aircraft)
        [Hcontrol, Hstability, Htrim, h, hcontrol, hstability, htrim, dedaDATCOM, SM] = CGLimit2(obj,DERDA)
        [DEHDA] = FlowInterference(obj,Dir,Aircraft,Aero)
        
        writeInput(obj,Input,AVLDir,fileName,FileId)
 
    end
end