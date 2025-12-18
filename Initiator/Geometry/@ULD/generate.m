function generate(obj)
%GENERATE Generates the geometry of one ULD

if obj.SecondChamfer
    x = [0 obj.Depth; 0 obj.Depth; 0 obj.Depth; 0 obj.Depth; 0 obj.Depth; 0 obj.Depth; 0 obj.Depth;];
    y = repmat([0; 0; obj.Width1; (obj.Width0-obj.Width1); obj.Width0; obj.Width0; 0;],1,2);
    z = repmat([obj.Height0; obj.Height0-obj.Height1; 0; 0; obj.Height0-obj.Height1; obj.Height0; obj.Height0;],1,2);
    
    XF = zeros(4,2);
    YF = [0 0;obj.Width1 obj.Width1; obj.Width0-obj.Width1 obj.Width0-obj.Width1; obj.Width0 obj.Width0];
    ZF = [obj.Height0-obj.Height1 obj.Height0; 0 obj.Height0; 0 obj.Height0; obj.Height0-obj.Height1 obj.Height0];
else
    x = [0 obj.Depth; 0 obj.Depth; 0 obj.Depth; 0 obj.Depth; 0 obj.Depth; 0 obj.Depth;];
    if ~obj.Mirror
        y = repmat([0; (obj.Width0-obj.Width1); obj.Width0; obj.Width0; 0; 0;],1,2);
        YF = [0 0; obj.Width0-obj.Width1 obj.Width0-obj.Width1; obj.Width0 obj.Width0];
    else
        y = repmat([obj.Width0; obj.Width1; 0; 0; obj.Width0; obj.Width0],1,2);
        YF = [obj.Width0 obj.Width0; obj.Width1 obj.Width1; 0 0];
    end 
    z = repmat([0; 0; obj.Height0-obj.Height1; obj.Height0; obj.Height0; 0;],1,2);
    
    XF = zeros(3,2);
    ZF = [0 obj.Height0; 0 obj.Height0; obj.Height0-obj.Height1 obj.Height0];
    
end

% Face geometry is not rotated/translated with the global 
%  Geometry.generate.m function.
% Therefore, it has to be done inside this function.
[XF,YF,ZF] = Geometry.rotate(XF,YF,ZF,obj.Orientation);
[XF,YF,ZF] = Geometry.translate(XF,YF,ZF,obj.Position);

obj.X = x;
obj.Y = y;
obj.Z = z;
obj.Face.X = XF;
obj.Face.Y = YF;
obj.Face.Z = ZF;

% Call superclass method
generate@Part(obj);
end