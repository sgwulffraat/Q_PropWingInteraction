function out = SlipDownwash(obj,input)
ref = obj.Aircraft.findPart(input.ref(~isspace(input.ref)));
alpha = deg2rad(input.setting.alpha);
AReff = input.geom.ARs + (input.geom.AR - input.geom.ARs) .* ...
        (input.V0./input.V1).^(input.geom.AR - input.geom.ARs);
end
