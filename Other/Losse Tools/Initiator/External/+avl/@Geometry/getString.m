function str = getString(self)
header = self.Header.getString;
surfaces = self.getAllStrings(self.Surfaces);
bodies = self.getAllStrings(self.Bodies);
str = sprintf([header '\n' surfaces '\n' bodies]);
end