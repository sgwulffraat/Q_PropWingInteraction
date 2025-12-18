function Model = addInertialLoads(Model,BeamWeights,Input)
% The load application module applies Inertial Loads to the beam element nodes

g = 9.81;
Model.ExtForces = Model.InitForces;
Model.ExtMoments = Model.InitMoments;
for i = 1:length(BeamWeights)
    NodeNOs = getBeamGlobalNodes(Model,i);    
    Model.ExtForces(NodeNOs,3) = Model.ExtForces(NodeNOs,3)-g*Input.Variables.nlimit*0.5*BeamWeights(i); % Add the nodal lift forces to the external forces array
%     Model.ExtForces(NodeNOs,3) = Model.ExtForces(NodeNOs,3)-g*0.5*BeamWeights(i); % Add the nodal lift forces to the external forces array
end

end