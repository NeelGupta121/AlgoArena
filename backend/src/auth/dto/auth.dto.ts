import { IsEmail, IsNotEmpty, IsString } from 'class-validator';

/** DEV ONLY: pick which seeded user to impersonate, by email. */
export class DevLoginDto {
  @IsEmail()
  @IsNotEmpty()
  email!: string;
}

export class GoogleLoginDto {
  // The Google ID token obtained on the client via google_sign_in.
  @IsString()
  @IsNotEmpty()
  idToken!: string;
}

export class RefreshDto {
  @IsString()
  @IsNotEmpty()
  refreshToken!: string;
}
