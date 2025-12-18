Universal Initiator Version 2.0

Copyright (C) 2013 Delft University of Technology
This software comes with ABSOLUTELY NO WARRANTY

## Introduction
This is the Initiator for transport aircraft.
The program run in the MATLAB environment and is developed in version R2013a, but should work in versions back to R011b.
It is possible to run the Initiator as a compiled binary on a machine with the MCR installed, for more information please review section "Build instructions".

## Running the Initiator
The easiest way to start the Initiator is by typing:
>> Initiator
in the MATLAB command prompt (or system prompt in case of a compiled binary).

The Initiator command has a few arguments which can be passed:
>> Initiator [filename] [--help] [--interactive] [--silent]
	filename		XML file
	--help			Show help
	--interactive	Run the Initiator in interactive mode (no runList needed in XML)
	--silent		No output to command prompt

In the directory are two helper-functions restore and clean which resp copy inputfiles from CleanInputFiles to the root or delete them.

## Developing for the Initiator
For development and debugging purposes it can be handy to be able to inspect and give commands to the Initiator directly.
A new InitiatorController object can be made with the command:
>> C = InitiatorController('filename.xml');
A module run can be done by calling:
>> C.runModule('ModuleName');
For more information please review the "Documentation" directory.

## Build instructions
In the directory "Build" a .prj file is created which contains the configuration to compile the Initiator.
If for some reason you need to build it from scratch,please include the following directories to the shared resources:
AnalysisModules, DesignModules, InitialDesignModules, WorkflowModules, External, Tools