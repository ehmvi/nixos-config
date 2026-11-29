# module: shared/ssh
# client ssh sans rsa, commun a nixos et nix-darwin.
# toutes les cles (utilisateur, signature, restic) sont en ed25519 et aucun
# host ne lance sshd : seul le client acceptait encore rsa.
# github, pi5 et games:2222 ont tous une cle d hote ed25519.
# le kex hybride mlkem768x25519 est deja en tete par defaut (openssh >= 10).
{
  programs.ssh.extraConfig = ''
    HostKeyAlgorithms -rsa-sha2-512,rsa-sha2-256,rsa-sha2-512-cert-v01@openssh.com,rsa-sha2-256-cert-v01@openssh.com,ssh-rsa
    PubkeyAcceptedAlgorithms -rsa-sha2-512,rsa-sha2-256,rsa-sha2-512-cert-v01@openssh.com,rsa-sha2-256-cert-v01@openssh.com,ssh-rsa
    CASignatureAlgorithms -rsa-sha2-512,rsa-sha2-256
  '';
}
