
%Collect engine weight breakdown
function Collect()

cd ..
cd ..
cd Data
cd 'Initiator Aero Results'
cd M06

dirlst = dir;


idx = 0;
for x = 1:length(dirlst)
    if contains(dirlst(x).name, 'converged')
        idx = idx +1;
        C = load(dirlst(x).name);
        
         
        % collect data req
        obj = C.C;
        Class2 = obj.getModuleResults('Class2WeightEstimation');
      
        Engine1 = Class2.Parts.Engine1;
        Output.Name = obj.Aircraft.Name;
        Output.Engine1DryEngineMass = Engine1.DryEngineMass.Mass;
        Output.Engine1PropulsionSystem = Engine1.PropulsionSystem.Mass;
        Output.Engine1Nacelle = Engine1.Nacelle.Mass;
        Output.Engine1Propeller = Engine1.Propeller.Mass;
        
        if isfield(Class2.Parts, 'Engine3')
            Engine3 = Class2.Parts.Engine3;
            Output.Engine3DryEngineMass = Engine3.DryEngineMass.Mass;
            Output.Engine3Nacelle = Engine3.Nacelle.Mass;
            Output.Engine3Propeller = Engine3.Propeller.Mass;
            if isfield(Engine3, 'PropulsionSystem')
                Output.Engine3PropulsionSystem = Engine3.PropulsionSystem.Mass;
                Output.GeneratorMass =[];
            else
                Output.Engine3PropulsionSystem = [];
                Output.GeneratorMass = Engine1.GeneratorMass.Mass;
            end
        else
            Output.Engine3DryEngineMass = [];
            Output.Engine3Nacelle = [];
            Output.Engine3Propeller = [];
            Output.Engine3PropulsionSystem = [];
            Output.GeneratorMass = [];

        end
        
        
        Outputs(idx) = Output;
    end
    
end
cd ..
cd ..
cd ..
cd Matlab
cd 'Post Processing'


%keyboard to pause before writing, in case there's an error in the output
%structure
%keyboard
writetable(struct2table(Outputs),'EngineWeightOutputs.xlsx');

end