classdef SimpleAircraft < handle
    % Shell for all components and drawing functionality
    
    properties
        Parts = {}
        axisHandle
    end
    
    methods
        function obj = SimpleAircraft(ax)
            obj.axisHandle = ax;
        end
        
        function addPart(obj,parts)
            if length(parts)>1
                for i = 1:length(parts)
                    obj.Parts{end+1} = parts(i);
                end
            else
                obj.Parts{end+1} = parts;
            end
        end
        
        function removePart(obj,part)
            % Check if part is composed of multiple parts
            if length(part)>1
                for i = 1:length(part)
                    obj.removePart(part(i));
                end
                return
            end
            % Check if part is already deleted
            if isa(part,'double') || ~isvalid(part)
                return
            end
            % Remove from drawing
            part.reset
            % Remove part from AC list
            iPart = cellfun(@(p) eq(p,part),obj.Parts);
            obj.Parts = obj.Parts(~iPart);
            % Remove part from its parent's Children list
            if length(part.Parent)==1
                iPart = cellfun(@(p) eq(p,part),part.Parent.Children);
                part.Parent.Children = part.Parent.Children(~iPart);
            else
                for i = 1:length(part.Parent)
                    iPart = cellfun(@(p) eq(p,part),part.Parent{i}.Children);
                    part.Parent{i}.Children = part.Parent{i}.Children(~iPart);
                end
            end
            % Remove children
            while ~isempty(part.Children)
                removePart(obj,part.Children{1})
            end
            % Delete part
            delete(part)
        end
        
        function Redraw(obj)
            for i = 1:length(obj.Parts)
                if ~obj.Parts{i}.Plotted
                    obj.Parts{i}.plot(obj.axisHandle);
                end
            end
        end
    end
    
end

