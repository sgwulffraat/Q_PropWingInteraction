function A = planform(obj)
%PLANFORM Calculates the planform

% Add planform of front and rear wings
A = obj.FrontWing.planform + obj.RearWing.planform;
end