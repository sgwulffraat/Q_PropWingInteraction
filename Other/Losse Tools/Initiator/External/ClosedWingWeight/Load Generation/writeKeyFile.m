function writeKeyFile(Input,AVLDir,FileName)
%writeKeyFile writes the AVL execution file from the Input structure

fid = fopen(strcat(AVLDir,FileName,'.key'),'w'); % Open an empty AVL execution file

cl = Input.Variables.nlimit*Input.Variables.ManoeuvreWeight/(0.5*Input.Variables.rho_air*Input.Variables.V^2*Input.Variables.RefSizes(1));

fprintf(fid,'%s\n',['load ' FileName '.avl']); % Load the AVL input filename into AVL
fprintf(fid,'%s\n','oper'); 
fprintf(fid,'%s\n','a');
fprintf(fid,'%s\n%g\n','c',cl); % Set the required lift coefficient for the simulation
fprintf(fid,'m\n');
fprintf(fid,'mn %g\n',Input.Variables.Mach); % Set the design Mach number for the analysis
fprintf(fid,'\n');
if Input.Variables.Trim == 1;
    fprintf(fid,'%s\n%s\n%g\n','d1','pm',0); % Set the trimming constraints, if necessary
end
fprintf(fid,'%s\n','x'); % Execute the AVL run
fprintf(fid,'%s\n','fs');
fprintf(fid,'%s\n',strcat([FileName '_stripforces.dat'])); % Save the strip forces to an output file
fprintf(fid,'%s\n','fn');
fprintf(fid,'%s\n',strcat([FileName '_coefficients.dat'])); % Save the coefficients to an output file
fprintf(fid,'%s\n','ft');
fprintf(fid,'%s\n',strcat([FileName '_totalforces.dat'])); % Save the total surface forces to an output file
fprintf(fid,'\nquit\n'); % close AVL

fclose(fid); % Close the AVL execution file
end
