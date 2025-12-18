function generate(obj)
%GENERATE Generates the square geometry
 
% Calculate the square coordinates, (0,0,0) is the centre

origin = [0 0 0]; %obj.Position +[obj.Length/2, 0 ,obj.Height/2];
size = [obj.Length, obj.Width, obj.Height];

obj.X=([0 1 1 0 0 0;1 1 0 0 1 1;1 1 0 0 1 1;0 1 1 0 0 0]-0.5)*size(1)+origin(1);
obj.Y=([0 0 1 1 0 0;0 1 1 0 0 0;0 1 1 0 1 1;0 0 1 1 1 1]-0.5)*size(2)+origin(2);
obj.Z=([0 0 0 0 0 1;0 0 0 0 0 1;1 1 1 1 0 1;1 1 1 1 0 1]-0.5)*size(3)+origin(3);

 
% Call superclass method
generate@Part(obj);
 
end