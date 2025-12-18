classdef PlotTool < WorkflowModule
%PLOTTOOL Workflow module which plots information to the screen or file
    
    properties
        FileFormat = 'epsc2'; % http://www.mathworks.nl/help/matlab/ref/print.html#f30-534567
        WriteToFile = false;
        WriteToScreen = true;
    end
    
    methods
        function obj = PlotTool(controllerHandle)
            obj = obj@WorkflowModule(controllerHandle);
            
            v = ver;
            if any(strcmp('Parallel Computing Toolbox', {v.Name}))
                p = @() isempty(getCurrentTask());
            else
                p = @() true;
            end
            if p() && ~exist('.plots','dir')
                mkdir('.plots');
            end
        end
        
        function delete(obj)
            v = ver;
            if any(strcmp('Parallel Computing Toolbox', {v.Name}))
                p = @() isempty(getCurrentTask());
            else
                p = @() true;
            end
            if p() && exist('.plots','dir')
                rmdir('.plots','s');
            end
            delete@WorkflowModule(obj);
        end
        
        handle = plotGeometry(obj,partNames,outer,alpha,newFigure)
        handle = plotLineGeometry(obj,newFigure,topViewHandle,sideViewHandle,frontViewHandle)
        saveGeometry(obj,format)
        
        makePlots(obj,moduleName)
        RefLinePlotter(obj)
        seatPlotter(obj,dim,pos,Class,figH)
    end
    
    methods (Static)
        addPlot(handle,plotName,moduleName);
        saveobjmesh(name,x,y,z,nx,ny,nz)
    end
    
end

