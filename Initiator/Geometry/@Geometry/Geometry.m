classdef Geometry < handle & matlab.mixin.Copyable
    %GEOMETRY Basic Geometry object
    %   Provides basic geometry functionality for the initiator
    
    %% Public properties
    properties (SetObservable, GetObservable)
        Position = [0 0 0];
        Orientation = [0 0 0];
    end
    
    %% Properties for interal use (and sub-classes)
    properties (Access = protected)
        Controller = InitiatorController.empty
        Generated = false;
        Generating = false;
        uGrid
        vGrid
        X = [];
        Y = [];
        Z = [];
    end
    
    % the GeneratedProperties list defines which properties require the
    % generate method to be called before they are available
    properties (SetObservable, GetObservable, SetAccess = protected, GetAccess = public)
        GeneratedProperties = {};
    end
    
    %% Public properties, but coupled with some get/get functions
    properties (Dependent = true, SetObservable, GetObservable)
        uGridSize
        vGridSize
    end
    
    methods
        %% Class instantiation method
        function obj = Geometry(controllerHandle)
            obj.Controller = controllerHandle;
            obj.Generated = false;
            % Add listeners for changes to the properties
            propList = properties(obj);
            for i = 1:length(propList)
                addlistener(obj,propList{i},'PostSet', ...
                    @Geometry.propertyChanged);
                addlistener(obj,'GeneratedProperties','PostSet', ...
                    @Geometry.generatedPropertiesChanged);
                
            end
        end
        
        %% Setter/Getter methods for gridsizes
        function set.uGridSize(obj,value)
            obj.uGrid = round(value * ...
                obj.Controller.getSetting('uGridScaling'));
        end
        
        function value = get.uGridSize(obj)
            if isempty(obj.uGrid)
                value = 10;
            else
                value = obj.uGrid;
            end
        end
        
        function value = get.vGridSize(obj)
            if isempty(obj.vGrid)
                value = 10;
            else
                value = obj.vGrid;
            end
        end
        
        function set.vGridSize(obj,value)
            obj.vGrid = round(value * ...
                obj.Controller.getSetting('vGridScaling'));
        end
        
        %% Geometry generation method
        function [X,Y,Z] = getGeometry(obj)
            if length(obj)>1
                error('Trying to generate an array! Loop over parts instead.')
            end
            if ~obj.Generated && ~obj.Generating
                obj.Generating = true;
                try
                    obj.generate;
                catch TheException
                	obj.Generating = false;
                    rethrow(TheException)
                end
                obj.Generating = false;
            end

            X = obj.X;
            Y = obj.Y;
            Z = obj.Z;
        end
        
        %% Geometry reset method
        function reset(obj)
            obj.Generated = false;
            obj.X = [];
            obj.Y = [];
            obj.Z = [];
        end
        
        %% Other methods
        area = surfaceArea(obj,type)
        area = planform(obj,direction)
        
    end
    
    %% Internal methods
    methods (Access = protected)
        generate(obj)
    end
    
    %% Static methods available outside this module
    
    methods (Static)
        % Geometry transformation
        [X,Y,Z] = translate(X,Y,Z,vector)
        [X,Y,Z] = rotate(X,Y,Z,angles,inv)
        
        % Geometry creation
        [X,Y,Z,V] = interpS(V,m,Type)
        [X,Y,Z] = SurfaceC2C(Curve1,Curve2,Shape1,Shape2,Type)
        [X,Y,Z,V] = bsplinefit(obj,p0,p1,p2,ps,pe,gridSize)
        
        % Checks
        [doIntersect] = intersect(G1,G2) % Boolean
        
        % Information about geometry
        [Distance] = getDistance(x,y);
        
        area = calculateArea(X,Y,Z)
    end
    
    %% Event handle methods, called when Observed properties changes
    methods (Static, Access = private)
        function propertyChanged(~,eventData)
            if eventData.AffectedObject.Generated
                eventData.AffectedObject.reset;
            end
        end
        
        function generatedPropertiesChanged(~,eventData)
            if ~isempty(eventData.AffectedObject.GeneratedProperties)
                for i = 1:length(eventData.AffectedObject.GeneratedProperties)
                    addlistener(eventData.AffectedObject, ...
                        eventData.AffectedObject.GeneratedProperties{i},'PreGet', ...
                        @Geometry.propertyAccessed);
                end
            end
        end
        
        function propertyAccessed(~,eventData)
            if ~eventData.AffectedObject.Generated && ~eventData.AffectedObject.Generating
                eventData.AffectedObject.Generating = true;
                eventData.AffectedObject.generate;
                eventData.AffectedObject.Generating = false;
            end
        end       
    end
end

