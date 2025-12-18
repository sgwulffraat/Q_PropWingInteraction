classdef Airfoil < Geometry
%AIRFOIL Airfoil object
    
    properties (SetObservable, GetObservable)
        Name % Airfoil name
        Chord = 1; % Chord length [m]
        Twist = 0; % Twist [deg]
        TcRatio % Thickness-to-chord ratio
        NoseShapePar = [0.4 0.5 0.4 0.5]; % Default shaping parameters for a loose BWB airfoil nose
        TailShapePar = [0.6 0.15 25*pi/180 0.6 0.15 25*pi/180]; % Default shaping parameters for a loose BWB airfoil tail
        
        Symmetric = false;
        Mirror = false; % "True" will produce a mirrored copy when plotted with the plot tool
        ScaleWithTwist = false; % "True" will stretch the X coordinates if twist~=0, see generate.m 
    end

    properties (SetObservable, GetObservable, SetAccess = protected)
        Upper % Upper surface, from LE to TE
        Lower % Lower surface, from LE to TE
        Data % Continuous airfoil surface, TE>LE>TE, upper surface first
        Shared % Multiple parameters, from LE to TE
        SourceData % Reference airfoil continuous surface, TE>LE>TE, upper surface first
    end
    
    properties (Access = private)
        OriginalTC % Reference airfoil thickness-to-chord ratio
        OriginalCamber % Reference airfoil maximum camber-to-chord ratio
        split % separating index of SourceData
    end
    
    methods
        
        % Class creation function, opens Database immediately.
        function obj = Airfoil(controllerHandle,NameorData,Position,Orientation)
            obj = obj@Geometry(controllerHandle);       
            if nargin > 2
                obj.Position = Position;
                obj.Orientation = Orientation;
            end
            if ischar(NameorData)
                obj.Name = NameorData;
                rawData = obj.loadAirfoil(NameorData);
            else
                rawData = NameorData;
            end
            
            % Reformat input data and check LE curvature with a very fine
            % resampling. This will determine if the LE has to be moved.
            [obj.SourceData,obj.split] = obj.parseAirfoil(rawData);
            [~,~,~,Data] = obj.resampleAirfoil(301,true);

            % Check if the leading edge will be changed and notify the user
            if min(Data(:,1)) ~= min(obj.SourceData(:,1))
                fprintf('Leading edge point definition of the %s airfoil has been updated.\n',obj.Name)
            end
            
            % Normalize the resampled airfoil (for possible new LE) and
            % run resampling again with reasonable number of points.
            [obj.SourceData,obj.split] = obj.parseAirfoil(Data);
            sampling = obj.Controller.getSetting('AirfoilPoints');
            [~,~,Shared,obj.SourceData] = obj.resampleAirfoil(sampling,true);
            obj.split = (size(obj.SourceData,1)+1)/2;
            
            obj.OriginalTC = max(Shared(:,4));
            obj.OriginalCamber = max(abs(Shared(:,5)));
            if ~ischar(NameorData)
                obj.Name = sprintf('AF %s', randstr(6));
            end
        end
        
        %% Properties which should reset the airfoil when set
        
        function set.Twist(obj,value)
            obj.Twist = value;
            obj.reset
        end      
        function set.Chord(obj,value)
            obj.Chord = value;
            obj.reset
        end
        function set.TcRatio(obj,value)
            obj.TcRatio = value;
            obj.reset
        end
        
        %% Properties which should call generate when get
        
        function Upper = get.Upper(obj)
            if ~obj.Generated
                obj.getGeometry;
            end
            Upper = obj.Upper;
        end
        function Lower = get.Lower(obj)
            if ~obj.Generated
                obj.getGeometry;
            end
            Lower = obj.Lower;
        end
        function Data = get.Data(obj)
            if ~obj.Generated
                obj.getGeometry;
            end
            Data = obj.Data;
        end
        function Shared = get.Shared(obj)
            if ~obj.Generated
                obj.getGeometry;
            end
            [upper,lower] = obj.separateAirfoil;
            Shared = obj.formatAirfoil(upper,lower);
        end
        
        %% Get current TcRatio
        
        function TcRatio = get.TcRatio(obj)
            % If wing has not given TcRatio yet
            if isempty(obj.TcRatio)
                TcRatio = obj.OriginalTC;
            else
                TcRatio = obj.TcRatio;
            end
        end
        
        %% Plot airfoil
        
        function handle = plot(obj)
            handle = figure;
            plot(obj.Shared(:,1),obj.Shared(:,2:5),'-o')
            xlabel('X [m]')
            ylabel('Y [m]')
            legend('Upper','Lower','Thickness','Camber')
            title(sprintf('Airfoil %s',obj.Name))
        end
        
        %% Additional functions
        
        [S]                         = area(obj)
        [rawData]                   = loadAirfoil(obj,Name)
        [parsedData,split]          = parseAirfoil(obj,Data);
        [Upper,Lower]               = separateAirfoil(obj,Data,SourceData,split)
        [Shared,Data]               = formatAirfoil(obj,Upper,Lower)
        
        %% Airfoil fitting
        
        [Upper,Lower,Shared,Data]   = resampleAirfoil(obj,n,forceSampling)
        [CSTu,CSTl,zeta_u,zeta_l]   = airfoil2CST(obj,N,Upper,Lower)
        [CPu,CPl]                   = airfoil2Bezier(obj,Order,Upper,Lower);
        
        %% Generate and reset
        
        function [X,Y,Z,Upper,Lower] = getGeometry(obj,transUpperLower)
            if nargin<2
                transUpperLower = false;
            end
            [X,Y,Z] = getGeometry@Geometry(obj);
            if transUpperLower
                [Upper(:,1),~,Upper(:,2)] = Geometry.translate(obj.Upper(:,1),[],obj.Upper(:,2),obj.Position);
                [Upper(:,1),~,Upper(:,2)] = Geometry.rotate(Upper(:,1),[],Upper(:,2),obj.Orientation);
                [Lower(:,1),~,Lower(:,2)] = Geometry.translate(obj.Lower(:,1),[],obj.Lower(:,2),obj.Position);
                [Lower(:,1),~,Lower(:,2)] = Geometry.rotate(Lower(:,1),[],Lower(:,2),obj.Orientation);
            else
                Upper = obj.Upper;
                Lower = obj.Lower;
            end
        end
        
        function reset(obj)
            reset@Geometry(obj);
        end
        
        function update(obj)
            obj.reset
            rawData = [];
            sampling = obj.Controller.getSetting('AirfoilPoints');
            [rawData] = loadAirfoil(obj,obj.Name);
            [obj.SourceData,obj.split] = obj.parseAirfoil(rawData);
            [~,~,~,Data] = obj.resampleAirfoil(sampling,true);

            % Check if the leading edge will be changed and notify the user
            if min(Data(:,1)) ~= min(obj.SourceData(:,1))
                fprintf('Leading edge point definition of the %s airfoil has been updated.\n',obj.Name)
            end
            
            % Normalize the resampled airfoil (for possible new LE) and
            % run resampling again with reasonable number of points.
            [obj.SourceData,obj.split] = obj.parseAirfoil(Data);
            [~,~,Shared,obj.SourceData] = obj.resampleAirfoil(sampling,true);
            obj.split = (size(obj.SourceData,1)+1)/2;
            
            obj.OriginalTC = max(Shared(:,4));
            obj.OriginalCamber = max(abs(Shared(:,5)));
        end
    end
    
    %% Airfoil creation using parameterization    
    methods (Static)      
        [y] = CST2side(CST,Xin,zeta)
        [y] = Bezier2side(CP,Xin)
        
        sectionFn = InterpolatorGenerator(airfoils, epsList, nPoints)
        
        function NewAirfoil = invert(InAirfoil)
            data = InAirfoil.SourceData;
            data(:,2) = -1 * data(:,2);
            data = flipud(data);
            NewAirfoil = Airfoil(InAirfoil.Controller, data, InAirfoil.Position, InAirfoil.Orientation);
        end
    end

    methods (Access = protected)
        generate(obj)
    end
end
