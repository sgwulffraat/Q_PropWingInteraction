function generate(obj)
%GENERATE Generate the engine geometry
%% Fans

if ~isempty(obj.Fan)
    obj.Fan.Position = obj.Position + [obj.FanOffsetX 0 0];
    obj.Fan.Orientation = obj.Orientation;
    
    obj.Fan.getGeometry;
end
%BLI prop, don't model centerbody
if ~(strcmpi(obj.Type,'ElectroProp') && strcmpi(obj.Location,'Fuselage') &&  (strcmpi(obj.Controller.getSetting('AeroPropModel'),'BLI') || strcmpi(obj.Controller.getSetting('AeroPropModel'),'BLIandLLM')))

    %% Nacelle

    if obj.Ducted
        obj.Nacelle.Position = obj.Position;
        obj.Nacelle.Orientation = obj.Orientation;

        % For Turbofans and DuctedFans, getGeometry will provide the Nacelle
        [X,Y,Z] = obj.Nacelle.getGeometry; % Global
        [X,Y,Z] = Geometry.rotate(X,Y,Z,-obj.Orientation);
        [X,Y,Z] = Geometry.translate(X,Y,Z,-obj.Position); % Local

        obj.X = X;
        obj.Y = Y;
        obj.Z = Z;
    end

    %% Centerbody

    if ~isempty(obj.Centerbody)
        obj.Centerbody.Position = obj.Position + [obj.FanOffsetX+obj.FanMotorOffset 0 0];
        obj.Centerbody.Orientation = obj.Orientation;   

        % If no nacelle, Engine.getGeometry will output Centerbody geometry
        if ~obj.Ducted
            [X,Y,Z] = obj.Centerbody.getGeometry; % Global
            [X,Y,Z] = Geometry.rotate(X,Y,Z,-obj.Orientation);
            [X,Y,Z] = Geometry.translate(X,Y,Z,-obj.Position); % Local

            obj.X = X;
            obj.Y = Y;
            obj.Z = Z;
        else  % just generate the centerbody so that the generated properties become available (beun actually)
            obj.Centerbody.getGeometry;
        end
    end      




    %% Motors

    Motors = obj.Motor;
    if isempty(obj.Centerbody) && ~isempty(obj.Fan)
        % Define motor to be in the Nacelle
        Motors(1).Position = obj.Fan.Position + [obj.Fan.SpinnerLength 0 0];
        Motors(1).Orientation = obj.Nacelle.Orientation; 
    elseif Motors(1).InFuselage
        % Motor is placed inside the fuselage (DUUC)
        Motors(1).Position(1) = obj.Centerbody.Position(1)*0.90;
        Motors(1).Position(2) = sign(obj.Centerbody.Position(2))*1.1*Motors(1).Diameter/2;
        Motors(1).Position(3) = Motors(1).Diameter;
        Motors(1).Orientation = obj.Centerbody.Orientation; %% needs fuselage or pylon orientation!
    else
        % By default, the motor is inside the Centerbody
        Motors(1).Position = obj.Centerbody.Position;
        Motors(1).Orientation = obj.Centerbody.Orientation;
    end

    if length(Motors) > 1
        % In case of a generator or boosted turbine, the 2nd motor is placed in
        % front of the first motor.
        Motors(2).Position = Motors(1).Position;
        Motors(2).Orientation = Motors(1).Orientation;

        Motors(1).Position = Motors(2).Position+[Motors(2).Length 0 0];
    end
    for i = 1:length(Motors)
        Motors(i).getGeometry;
    end

end
% Call superclass method
generate@Part(obj);

end