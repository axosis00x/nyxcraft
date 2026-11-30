{
  username = "axosis00x";
  fullName = "axosis00x";
  repoPath = "/home/axosis00x/nyxcraft";
  git = {
    name = "axosis00x";
    email = "130370071+axosis00x@users.noreply.github.com";
  };
  ssh.githubIdentityFile = "~/.ssh/github";
  timezone = "Asia/Kathmandu";
  stateVersion = "26.05";
  boot = {
    loader = "systemd-boot";
    efiMount = "/boot";
    grubDevice = "";
  };
  nvidiaOptimus = true;
  dataDrive = true;
  vm = false;
  features = {
    virtualization = true;
    games = true;
    coding = true;
    apps = true;
    extras = true;
  };
}
